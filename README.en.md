<div align="center">
    <img width="200" height="200" src="assets/images/logo/logo.png" alt="PiliNaraFuture logo">
    <h1>PiliNaraFuture</h1>
</div>

<div align="center">

[中文](README.md) | English

![GitHub repo size](https://img.shields.io/github/repo-size/wenxig/PiliNaraFuture)
![GitHub Repo stars](https://img.shields.io/github/stars/wenxig/PiliNaraFuture)
![GitHub all releases](https://img.shields.io/github/downloads/wenxig/PiliNaraFuture/total)

</div>

<div align="center">
    <p>A third-party Bilibili client built with Flutter</p>

<img src="assets/screenshots/510shots_so.png" width="32%" alt="PiliNaraFuture mobile screenshot" />
<img src="assets/screenshots/174shots_so.png" width="32%" alt="PiliNaraFuture mobile screenshot" />
<img src="assets/screenshots/850shots_so.png" width="32%" alt="PiliNaraFuture mobile screenshot" />
<br/>
<img src="assets/screenshots/main_screen.png" width="96%" alt="PiliNaraFuture desktop screenshot" />
<br/>
</div>

<br/>

## Download

Download a build from [Releases](https://github.com/wenxig/PiliNaraFuture/releases), or clone the repository and build it locally.

## What's different

- **Danmaku likes** appear before the comment and any leading merge count. Popular comments show a gold thumbs-up, filled if you liked them and outlined otherwise. Other comments show a solid white thumbs-up only if you liked them.
- **Android page restoration.** When you return from Recents after Android has reclaimed the app process, the app tries to restore your home tab and supported pages, including videos, live streams, search results, favorites, and history. You can turn off page restoration in Settings.
- **Read status for creator updates.** The app remembers which creators' updates you've read for each signed-in account and shows the unread indicator again when a creator posts something new.
- **Settings migration.** Import compatible older settings from **About → Import/Export Settings**. Settings exports omit AI API keys and WebDAV passwords.
- **Local diagnostics.** View network request and audio session failures under **About → Error Logs**. The log file has a size limit.

See the full feature list in [upstream PiliNara](https://github.com/Starfallan/PiliNara).

## Disclaimer

PiliNaraFuture is a personal project developed for educational purposes, intended only for learning and testing. Please delete it within 24 hours of downloading.
All APIs used were collected from the official website. This project does not provide any cracked content.

Forked from [Starfallan/PiliNara](https://github.com/Starfallan/PiliNara).
Credit to the original project: [guozhigq/pilipala](https://github.com/guozhigq/pilipala).
Credit to the upstream project: [orz12/PiliPalaX](https://github.com/orz12/PiliPalaX).
Credit to the upstream project: [bggRGjQaUbCoE/PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus)
This repository makes more extensive changes. Thank you to the original authors for sharing their work as open source.

Thank you for using PiliNaraFuture.

## Acknowledgements

- [bilibili-API-collect](https://github.com/SocialSisterYi/bilibili-API-collect)
- [flutter_meedu_videoplayer](https://github.com/zezo357/flutter_meedu_videoplayer)
- [media-kit](https://github.com/media-kit/media-kit)
- [dio](https://pub.dev/packages/dio)
- And others

## Star History

<a href="https://star-history.dera.page/#wenxig/PiliNaraFuture">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://star-history.dera.page/svg?repos=wenxig/PiliNaraFuture&theme=dark" />
   <source media="(prefers-color-scheme: light)" srcset="https://star-history.dera.page/svg?repos=wenxig/PiliNaraFuture" />
   <img alt="Star History Chart" src="https://star-history.dera.page/svg?repos=wenxig/PiliNaraFuture" />
 </picture>
</a>

## Building from source

Run `node tool/generate_proto.mjs` from the project root after checkout or when the files under `proto/` change. This prepares the Dart bindings for Flutter commands using the project Flutter SDK (preferring FVM) and npx from Node.js. The `vp run dev` task, VS Code launch configurations and release workflows run this step automatically.
