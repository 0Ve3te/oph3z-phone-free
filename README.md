# oph3z-phone

A custom, iPhone-style phone for FiveM. It works on ESX, QBCore and Qbox, and comes with a full set of apps, calls, messages, a camera, music, a social app and more, all built to feel like a real smartphone.

> This is a beta release. Please read the [Beta and feedback](#beta-and-feedback) part before reporting anything.

## Showcase

See it in action: [YouTube video](YOUTUBE-LINK-HERE)
<!-- Replace YOUTUBE-LINK-HERE with your video link. -->

## Features

The phone looks and feels like an iPhone. It scales to any screen size and has a lock screen with a live clock, the date and your notifications, a home screen with apps you can move around, a control center and a dynamic island. There is also a walk mode so you can move around while using it, and the whole interface is available in English and Turkish, with more languages coming later.

You can open the phone with a key (F1 by default), a command, or as an inventory item.

Apps included:

- **Phone**: real voice calls through pma-voice, with ringtones, a recents list, a speaker mode so players next to you can hear the call, a proper "phone to your ear" animation, and FaceTime-style video calls.
- **Messages**: iMessage-style chats with GIFs, voice messages, group chats, and sharing of photos, location and money.
- **Camera and Photos**: take photos and videos with a front or back camera, save them to your gallery, and AirDrop them to players nearby.
- **Music**: search and play real songs, build playlists, and play out loud so people around you hear it too.
- **Twexa**: a built-in social app, a bit like X (Twitter), where players post, follow, reply and repost.
- **Marketplace**: buy and sell in the city. Post cars, houses or items with photos and a price.
- **Wallet**: check your balance and transactions, send and receive money, and pay bills.
- **Mail**: send and read emails right from the phone.
- **Maps**: a live map with GPS and saved locations.
- **Clock**: set alarms and timers that nearby players can hear too.
- **Calculator**: a simple everyday calculator.
- **Settings**: change the wallpaper, brightness, language, ringtones and more.
- **App Store**: install or remove apps on the phone.

This already covers all the base features you need to use a phone in roleplay, nothing important is missing. I also have a few more custom apps in mind that I will build and add to the phone over time.

## Third-party apps

Developers can build their own apps and add them to the phone without touching the main code. There is a separate starter template for that:

[oph3z-phone-app-template](TEMPLATE-REPO-LINK-HERE)
<!-- Replace TEMPLATE-REPO-LINK-HERE with the template repo link. -->

## Tech stack

- Interface: React 18, Redux Toolkit, Vite, and plain CSS
- Game side: Lua 5.4
- Storage: JSON files, one per player (MySQL is only used for billing)
- Voice and sound: pma-voice and xsound
- Video calls: WebRTC

## Requirements

- One framework: ESX, QBCore or Qbox (older ESX and QB versions work too)
- pma-voice, for calls and voice
- xsound, for ringtones, music and alarm sounds
- A MySQL resource (oxmysql, ghmattimysql or mysql-async), only needed for the billing and invoices feature
- An inventory (ox_inventory, qb-inventory, qs-inventory or codem-inventory), only if you want the phone as an item
- ffmpeg on the server, optional, only for recording video with nearby players' voices

## Installation

1. Download the resource and put it in your resources folder, for example `resources/[phone]/oph3z-phone`. The interface is already built and included, so you can run it as is.

2. Add it to your `server.cfg`, after your framework, pma-voice, xsound and your MySQL resource:

   ```cfg
   ensure oph3z-phone
   ```

3. Open `config.lua` and set it up for your server:

   - `Config.Framework`: esx, oldesx, qb, oldqb or qbox
   - `Config.MySQL`: oxmysql, ghmattimysql or mysql-async
   - `Config.Inventory`: your inventory resource
   - `Config.Keybind`: the key that opens the phone (F1 by default)
   - The billing options, if you use invoices

4. Add your own API keys in `config.lua`. The phone does not come with any keys, so the apps below will not work until you add yours:

   - Music needs a YouTube Data API v3 key to search and play songs (`Config.Music.apiKey`)
   - Messages needs a GIPHY key to send GIFs (`Config.Gif.apiKey`)
   - Camera needs Fivemanage or a Discord webhook to upload photos and videos (`Config.Camera`)

5. Optional: use the phone as an item. Add this to `ox_inventory/data/items.lua`:

   ```lua
   ['phone'] = {
       label = 'Phone',
       weight = 190,
       stack = false,
       close = true,
       description = 'A smartphone',
       client = { export = 'oph3z-phone.usePhone' },
   },
   ```

   Then set `Config.RequireItem = true` if you want the phone to open only when the player has the item.

   > Note: the phone was tested with ox_inventory, but it supports more inventories. The snippet above is just an ox_inventory example, so add the item the way your own inventory expects. See `config.lua` for the supported inventories.

6. Optional: record video with nearby players' voices. Install ffmpeg on the server, set `Config.VideoAudio = 'nearby'` in `config.lua`, and add this line to your `server.cfg`:

   ```cfg
   add_unsafe_child_process_permission oph3z-phone
   ```

## Video calls on a public server

Video calls (FaceTime) send the picture over WebRTC. The voice still goes through pma-voice, only the video image uses WebRTC.

- On the same PC or the same local network, video calls just work and you don't have to set up anything.
- On a real server where players are on different internet connections, most will connect fine, but players behind a strict router or mobile/CGNAT internet will get stuck on "Connecting video". To make it work for everyone, you need to add a TURN server.

A TURN server is just a relay that passes the video through when two players can't reach each other directly. WebRTC always tries a direct connection first and only uses the relay when it has to, so it carries only the calls that really need it. Only the video goes through it (the voice stays on pma-voice), which is about 1 to 2 Mbps per relayed call.

Add your TURN server to `Config.VideoCall.IceServers` in `config.lua`:

```lua
Config.VideoCall = {
    IceServers = {
        { urls = 'stun:stun.l.google.com:19302' },
        { urls = 'turn:YOUR_TURN_HOST:3478', username = 'user', credential = 'pass' },
    },
}
```

You have two ways to get a TURN server:

- Use a hosted one (easiest). Services like Cloudflare, Metered / OpenRelay (has a free tier) or Twilio give you a host, a username and a password. Paste them into the list above.
- Host your own with `coturn` on your VPS. Set a username and password, then open port 3478 (UDP and TCP), port 5349 (for TLS, optional) and the relay UDP port range (coturn uses 49152 to 65535 by default). Point it at `turn:your-vps-ip:3478`.

You don't need to change any FiveM settings for this, only the ICE list above.

## Configuration

Everything lives in `config.lua`, and each option has a short note next to it: the open key, the walk key, which apps show up, ringtones, how far away players can hear calls and music, and the API keys. Change what you need and restart the resource.

## Development

The interface is already built and shipped in the `build` folder, so you do not need Node.js just to run the phone. You only need it if you want to change the interface yourself. For that you need Node.js 18 or newer:

```bash
cd resources/[phone]/oph3z-phone/web
npm install
npm run build
```

This rebuilds the `build` folder at the root of the resource. Run `npm run build` again after each change you make in `web/src`.

## Beta and feedback

Right now this is a beta. I have only been able to test it with two clients on the same PC, so there are probably a few bugs I have not run into yet. If you find one, or you have an idea or a suggestion, join the Discord and let me know:

[Discord server](DISCORD-INVITE-HERE)
<!-- Replace DISCORD-INVITE-HERE with your Discord invite. -->

## License

This project is free to use and modify for personal and commercial use.

You are allowed to:

- Use this phone script on your own FiveM server.
- Modify, edit, and customize the source code as you wish.
- Create and sell third-party apps, plugins, integrations, or other products that work with this phone.
- Create your own products based on modified versions of this project, as long as they contain significant original work.

You are **not allowed to**:

- Sell or redistribute the original version of this project.
- Sell this project with only minor changes, such as small bug fixes, renaming, cosmetic changes, or minimal modifications.
- Re-upload, publish, or claim this project as your own work.
- Remove the original credits or license information.

The purpose of this license is to allow the community to use, improve, and build upon this project while preventing simple reselling or re-release of the original product.

## Screenshots

<img width="310" height="642" alt="1 - lockscreen" src="https://github.com/user-attachments/assets/a24cdc4e-a7f6-4e7f-af2c-a12af8d0dfac" />
<img width="310" height="642" alt="2 - homescreen" src="https://github.com/user-attachments/assets/1fd85c33-a9d8-49cf-a7e6-50cebe0eb43b" />
<img width="310" height="642" alt="3 - homescreen 2" src="https://github.com/user-attachments/assets/b271e49b-2b69-47b7-98ab-24351ded6834" />
<img width="310" height="642" alt="3 - homescreen 3" src="https://github.com/user-attachments/assets/131cc61a-26fd-40d5-ab4b-4e5aa2669e3f" />
<img width="310" height="642" alt="4 - settings" src="https://github.com/user-attachments/assets/d52997a6-f92f-4067-b983-51c2b3fe5df3" />
<img width="310" height="642" alt="5 - phones" src="https://github.com/user-attachments/assets/463a9a0a-3ce5-4926-a4ae-a9b91afeadc0" />
<img width="310" height="642" alt="6 - messages" src="https://github.com/user-attachments/assets/5fef8654-f02a-4028-864b-b81e2bb4a3da" />
<img width="310" height="642" alt="7 - camera" src="https://github.com/user-attachments/assets/ff922ee4-06de-4ec3-84cf-f86783d51fc6" />
<img width="310" height="642" alt="8 - photos" src="https://github.com/user-attachments/assets/d092b879-745e-4f1d-b850-323265119bcc" />
<img width="310" height="642" alt="9 - mail" src="https://github.com/user-attachments/assets/bf2cb5b0-d12e-4e87-9e0b-0e20b7110274" />
<img width="310" height="642" alt="10 - wallet" src="https://github.com/user-attachments/assets/95c6220b-abeb-4a0b-ba48-dd5f78dce646" />
<img width="310" height="642" alt="11 - maps" src="https://github.com/user-attachments/assets/eb60e5ab-ac41-4826-8e60-035b4d407fe1" />
<img width="310" height="642" alt="12 - clock" src="https://github.com/user-attachments/assets/924983d5-5af2-4091-ae13-27e267efbd26" />
<img width="310" height="642" alt="13 - calculator" src="https://github.com/user-attachments/assets/c1b7675d-19af-4f22-9242-5daa322effb5" />
<img width="310" height="642" alt="14 - app store" src="https://github.com/user-attachments/assets/6cdbd4b0-6094-48c3-9eb3-ad58018b2b31" />
<img width="310" height="642" alt="15 - twexa" src="https://github.com/user-attachments/assets/976c4e74-3476-4568-bd56-02088429739f" />
<img width="310" height="642" alt="16 - marketplace" src="https://github.com/user-attachments/assets/9fc774d8-2ba5-4632-871c-19b620a29ff0" />
<img width="310" height="642" alt="17 - music" src="https://github.com/user-attachments/assets/e368f9b1-c265-4656-a864-a01f1ab52790" />