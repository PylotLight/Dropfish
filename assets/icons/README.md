# Dropfish app icon

The Dropfish icon is a 3D sculpted fish rendered from the original
`Dropfish-Full-Icon-Source` Blood scene (`dropfish_icon.blood`) with
[Bloodshot](https://github.com/anomalyco/bloodshot) v0.1.1 (Blood 0.0.23), then
packaged with a silhouette matte pass into 1024 px straight-alpha RGBA PNGs.

- `Dropfish.icns` — primary macOS app icon (cyan/blue variant, matching the app accent).
- `Dropfish-Ruby.icns` — alternative ruby variant.
- `Dropfish-Cyan-Icon.png`, `Dropfish-Ruby-Icon.png` — 1024 px source renders.
- `Dropfish-Cyan-Icon-64.png`, `Dropfish-Ruby-Icon-64.png` — 64 px previews.

`scripts/build.sh` copies `Dropfish.icns` into `Dropfish.app/Contents/Resources/`
and `config/Info.plist` sets `CFBundleIconFile` to `Dropfish.icns`.

## Re-rendering

```sh
git clone --depth 1 --branch v0.1.1 https://github.com/anomalyco/bloodshot.git
cd bloodshot && ./scripts/bloodshot setup
cp /path/to/dropfish_icon.blood src/examples/flagship/
./scripts/bloodshot build dropfish_icon

# in a directory with export_icon.py and Pillow + NumPy installed:
BLOODSHOT_SPP=96  /path/to/bloodshot/target/dropfish_icon --still ruby-beauty.png --size 1024x1024 --scale 1 --at f0 --set red=1 --set glass=0.46
BLOODSHOT_SPP=96  /path/to/bloodshot/target/dropfish_icon --still cyan-beauty.png --size 1024x1024 --scale 1 --at f0 --set red=0 --set glass=0.48
BLOODSHOT_SPP=128 /path/to/bloodshot/target/dropfish_icon --still fish-matte.png  --size 1024x1024 --scale 1 --at f0 --set mask=1
python3 export_icon.py
```

The `.icns` files are built with `iconutil -c icns` from an `.iconset` holding
16/32/128/256/512 px @1x and @2x LANCZOS resizes of the 1024 px PNG.
