ServerConfig = {}

-- Photo / video uploads (Camera, voice messages, profile pictures).
ServerConfig.Camera = {
    provider = 'fivemanage', -- 'discord' or 'fivemanage'

    discord = {
        webhook = '',
    },

    fivemanage = {
        apiKey = 'qpaZqe9fxjgrk7DuCjC5duP7E5z76AZu', -- your Fivemanage API key: https://fivemanage.com
        url = 'https://api.fivemanage.com/api/v3/file',
    },
}

-- GIFs (Messages). Free key from https://developers.giphy.com (pick API, not SDK).
ServerConfig.Gif = {
    apiKey = 'kfEvOvpJporsTKxRiQWUNrrNPp5rHXs6',
}