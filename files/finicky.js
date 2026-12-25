module.exports = {
  defaultBrowser: "Google Chrome",

  handlers: [
    {
      match: ({ url }) =>
        url.host === "chatgpt.com" ||
        url.host === "chat.openai.com",

      browser: {
        name: "chat",
      },
    },
  ],
};