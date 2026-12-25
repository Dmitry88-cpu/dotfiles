import os
import subprocess
import tempfile
import shutil
from pathlib import Path

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as tmp:
    home = Path(tmp).resolve()
    env = dict(os.environ, HOME=str(home), ZDOTDIR=str(home))
    env.pop('DOT_REVIEW', None)

    def run(*args, ok=True):
        result = subprocess.run([root/'dot', *args], env=env, capture_output=True, text=True)
        assert (result.returncode == 0) == ok, (args, result.stdout, result.stderr)

    shell = home/'.zshrc'
    shell.write_text('keep')
    run('link', ok=False)
    assert shell.read_text() == 'keep' and not (home/'.zprofile').exists()
    shell.unlink()
    shell.symlink_to('missing')
    run('link', ok=False)
    assert shell.is_symlink()
    shell.unlink()
    shell.write_bytes((root/'files/zsh/zshrc').read_bytes())
    nvim = home/'.config/nvim'
    shutil.copytree(root/'files/nvim', nvim)
    run('plan','link')
    assert not shell.is_symlink() and not (home/'.dotfiles-backups').exists()
    run('link')
    assert shell.resolve() == root/'files/zsh/zshrc'
    run('link')
    backup, = (home/'.dotfiles-backups').iterdir()
    gitfile = home/'.gitconfig'
    expected = gitfile.read_bytes()
    gitfile.write_text('changed')
    run('rollback', backup.name, ok=False)
    assert shell.is_symlink() and gitfile.read_text() == 'changed'
    gitfile.write_bytes(expected)
    run('rollback', backup.name)
    assert not shell.is_symlink() and shell.read_bytes() == (root/'files/zsh/zshrc').read_bytes()
    assert not gitfile.exists() and not nvim.is_symlink() and (nvim/'init.lua').is_file()
    run('rollback', backup.name)
    print('OK: plan, conflicts, links, repeat, rollback')
