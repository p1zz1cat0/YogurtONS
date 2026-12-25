# OnscripterYuri for Yoghourt

The ONScripter runtime of [Yoghourt](https://github.com/p1zz1cat0/Yoghourt), a visual novel launcher for macOS.

This fork supports macOS on Apple silicon only. For Windows, Linux, Android, web and RetroArch, use the upstream project, [YuriSizuku/OnscripterYuri](https://github.com/YuriSizuku/OnscripterYuri).

## Build

Run this command at the root of the Yoghourt repository:

``` bash
./build onscripter
```

`Runtime.lock.json` in that repository pins the dependencies.

## Usage

``` bash
./onsyuri --root /path/to/game --save-dir /path/to/save --font /path/to/default.ttf --enc:sjis
```

Run `./onsyuri --help` for all options.

## Credits

Based on [OnscripterYuri](https://github.com/YuriSizuku/OnscripterYuri) by YuriSizuku and [ONScripter-Jh](https://github.com/jh10001/ONScripter-Jh) by jh10001.

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
