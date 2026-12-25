"""File and macOS preference transactions for ./dot. Requires Apple CLT Python."""
import hashlib
import json
import os
import plistlib
import re
import shutil
import subprocess
import sys
from datetime import datetime
from pathlib import Path

HOME = Path.home()
ROOT = Path(__file__).resolve().parent
BACKUPS = HOME / '.dotfiles-backups'
os.umask(0o077)


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def fingerprint(path):
    if path.is_symlink():
        return 'link:' + os.readlink(path)
    if not path.exists():
        return None
    if path.is_file():
        return hashlib.sha256(path.read_bytes()).hexdigest()
    require(path.is_dir(), f'Особый файл: {path}')
    contents = [(item.name, fingerprint(item)) for item in sorted(path.iterdir())]
    return hashlib.sha256(json.dumps(contents).encode()).hexdigest()


def preference(domain, key):
    data = subprocess.check_output(['defaults', 'export', domain, '-'])
    return plistlib.loads(data).get(key) if data.strip() else None


def set_pref(domain, key, value):
    if value is None:
        subprocess.run(['defaults', 'delete', domain, key], check=True)
    else:
        kind = {bool: '-bool', str: '-string', float: '-float', int: '-int'}[type(value)]
        subprocess.run(['defaults', 'write', domain, key, kind, str(value)], check=True)


def current(item):
    if 'domain' in item:
        return preference(item['domain'], item['key'])
    return fingerprint(HOME / item['key'])


def rollback(name):
    require(re.fullmatch(r'[0-9-]+', name), 'Нужен ID из ./dot link или install')
    folder = BACKUPS / name
    actions = json.loads((folder / 'manifest.json').read_text())
    pending = []
    for item in reversed(actions):
        key = item['key']
        state = current(item)
        if state == item['before']:
            continue
        if state is None and 'source' in item and (folder / 'staged' / f'original-{actions.index(item)}').is_dir():
            require(fingerprint(folder / key) == item['before'], f'Повреждена копия {key}')
            pending.append(item)
            continue
        require(state == item['after'], f'После установки изменён {key}, откат остановлен')
        if 'source' in item:
            require(fingerprint(ROOT / item['source']) == item['digest'], f'Изменён источник {key}')
        if 'domain' not in item:
            require(fingerprint(folder / key) == item['before'], f'Повреждена копия {key}')
        pending.append(item)
    for item in pending:
        key = item['key']
        if 'domain' in item:
            set_pref(item['domain'], key, item['before'])
        elif item['before'] is None:
            (HOME / key).unlink()
        elif (folder / key).is_dir():
            target = HOME / key
            if target.is_symlink():
                target.unlink()
            os.rename(folder / key, target)
        else:
            os.replace(folder / key, HOME / key)
        print('Восстановлено:', key)


def apply(actions, payloads):
    if not actions:
        print('Изменений нет')
        return
    folder = BACKUPS / datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    folder.mkdir(parents=True, mode=0o700)
    print('Резервная копия:', folder, flush=True)
    staged = folder / 'staged'
    staged.mkdir()
    for i, item in enumerate(actions):
        if 'domain' in item:
            continue
        key = item['key']
        target = HOME / key
        if item['before'] is not None:
            backup = folder / key
            backup.parent.mkdir(parents=True, exist_ok=True)
            if target.is_dir():
                shutil.copytree(target, backup, symlinks=True)
            else:
                shutil.copy2(target, backup)
            require(fingerprint(backup) == item['before'], f'Ошибка копирования {key}')
        new = staged / str(i)
        if 'source' in item:
            new.symlink_to(ROOT / item['source'])
        else:
            new.write_bytes(payloads[key])
        require(fingerprint(new) == item['after'], f'Ошибка подготовки {key}')
    (folder / 'manifest.json').write_text(json.dumps(actions, indent=2))
    for i, item in enumerate(actions):
        key = item['key']
        require(current(item) == item['before'], f'Конфликт {key}')
        if 'domain' in item:
            set_pref(item['domain'], key, item['after'])
        else:
            target = HOME / key
            target.parent.mkdir(parents=True, exist_ok=True)
            # A non-empty directory cannot be replaced atomically with a symlink.
            original = staged / f'original-{i}'
            if target.is_dir():
                target.rename(original)
            try:
                os.replace(staged / str(i), target)
            except BaseException:
                if original.exists() and not os.path.lexists(target):
                    original.rename(target)
                raise
        require(current(item) == item['after'], f'Ошибка проверки {key}')


def main(args):
    if args[0] == 'rollback':
        require(len(args) == 2, 'Укажи ID')
        rollback(args[1])
        return
    split = args.index('--')
    mode, prefix = args[split-1], args[split+1]
    records = iter(args[split+2:])
    actions, payloads, conflicts = [], {}, []
    full = mode in ('install', 'status')
    # Only the initial migration may replace reviewed, differing originals.
    approved = {}
    if os.getenv('DOT_REVIEW'):
        approved = json.loads(Path(os.environ['DOT_REVIEW']).read_text())

    def plan_file(key, source=None, data=None):
        target = HOME / key
        require(not Path(key).is_absolute() and '..' not in Path(key).parts and
                target.parent.resolve() == target.parent, f'Проверь путь {key}')
        before = fingerprint(target)
        item = dict(key=key, before=before)
        if source:
            src = ROOT / 'files' / source
            require(src.exists() and src.resolve() == src, f'Нет источника {source}')
            item.update(source=str(src.relative_to(ROOT)), digest=fingerprint(src),
                        after='link:' + str(src))
        else:
            item['after'] = hashlib.sha256(data).hexdigest()
            payloads[key] = data
        if before == item['after']:
            print('✓', key, '→ ' + source if source else '')
        elif target.is_symlink() or (before is not None and before != item.get('digest')
                                    and approved.get(key) != before):
            conflicts.append(key)
            print('Конфликт:', key)
        else:
            print('Подключить:', key, '→ ' + source if source else '')
            actions.append(item)

    for kind in records:
        first, second = next(records), next(records)
        if kind == 'pref':
            dtype, raw = next(records), next(records)
            if full:
                value = raw if dtype == 'string' else json.loads(raw)
                before = preference(first, second)
                require(type(before) in (str, bool, float, int, type(None)), f'Тип {second}')
                print('✓' if before == value else 'Настроить:', first, second, value)
                if before != value:
                    actions.append(dict(domain=first, key=second, before=before, after=value))
        elif kind == 'editor':
            if full:
                key = f'Library/Application Support/{first}/User/settings.json'
                if os.path.lexists(HOME / key):
                    print('Сохранить локально:', key)
                else:
                    template = (ROOT / 'files' / first / 'settings.json.in').read_bytes()
                    plan_file(key, data=template.replace(b'@BREW@', prefix.encode()))
        elif kind == 'link' or full:
            plan_file(second, source=first)
    gitfile = HOME / '.gitconfig'
    include = b'[include]\n\tpath = ~/.config/git/dotfiles\n'
    if not os.path.lexists(gitfile):
        plan_file('.gitconfig', data=include)
    elif approved.get('.gitconfig') and fingerprint(gitfile) == approved['.gitconfig']:
        original = gitfile.read_bytes()
        user = original[original.index(b'[user]'):original.index(b'[core]')]
        plan_file('.gitconfig', data=include + user)
    elif include not in gitfile.read_bytes():
        print('Сохранить существующий ~/.gitconfig. Подключи ~/.config/git/dotfiles вручную')
    if approved.get('.zshrc') and fingerprint(HOME / '.zshrc') == approved['.zshrc']:
        original = (HOME / '.zshrc').read_bytes()
        plan_file('.zshrc.local', data=original[original.index(b'# AirPods Bluetooth'):])
    require(len({(a.get('domain'), a['key']) for a in actions}) == len(actions), 'Повтор пути в конфиге')
    if mode == 'status':
        return
    require(not conflicts, 'Остановлено до записи. Проверь конфликты.')
    if args[0] != 'plan':
        apply(actions, payloads)


if __name__ == '__main__':
    main(sys.argv[1:])
