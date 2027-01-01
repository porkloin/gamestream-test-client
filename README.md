# gamestream-test-client

A headless Moonlight client for testing GameStream hosts (Moonshine, Sunshine, Apollo). It streams an app, optionally over a bad network that it simulates, and reports what a Moonlight client would have seen.

It's built on [moonlight-common-c](https://github.com/moonlight-stream/moonlight-common-c), so the protocol side is the same as in the real clients.

To test a Moonshine PR on your own GPU, use [moonshine-test-headless](https://github.com/porkloin/moonshine-test-headless), which runs this for you.

## Install

You need podman, and `~/.local/bin` in your `PATH`.

```sh
curl -fL https://raw.githubusercontent.com/porkloin/gamestream-test-client/main/bin/gamestream-test-client \
  -o ~/.local/bin/gamestream-test-client
chmod +x ~/.local/bin/gamestream-test-client && ln -sf gamestream-test-client ~/.local/bin/gtc
```

To update, run `podman pull ghcr.io/porkloin/gamestream-test-client`.

## Usage

```sh
gtc -H 192.168.1.20 pair 1234      # enter 1234 on the host
gtc -H 192.168.1.20 list
gtc -H 192.168.1.20 stream Desktop --loss-frame-every 120
```

This prints a summary of frames, keyframes, decode errors, stalls and recovery requests. Save it with `--json`, or get a row per frame with `--csv`.

`--expect` turns a run into a test, and can be repeated. It exits 3 if the condition doesn't hold:

```sh
gtc -H 192.168.1.20 stream Desktop --expect 'idr<=1' --expect 'decode_errors==0'
```

## Stream behavior flags

| Flag | Example | |
|---|---|---|
| `--loss-frame-every N` | `120` | Drop every Nth frame |
| `--loss-random PCT` | `1` | Drop random packets |
| `--loss-burst N:MS` | `10:500` | Drop N packets in a row every MS ms |
| `--loss-bursty PCT:LEN` | `2:8` | Drop packets in random bursts, like Wi-Fi |
| `--delay MS[:JITTER]` | `30:20` | Latency and jitter |
| `--reorder PCT:MS` | `5:10` | Let later packets overtake |
| `--duplicate PCT` | `2` | Deliver packets twice |
| `--rate KBPS[:QUEUE_MS]` | `15000:50` | Limit the bandwidth |
| `--decode-delay MS` | `20` | Act like a slow decoder |
| `--no-rfi`, `--no-ack` | | Act like an older client |
| `--click-every MS` | `1000` | Measure click-to-photon latency, with [clickflash](https://github.com/porkloin/clickflash) as the app |
| `--check-picture` | | Check every frame for corruption, with [framestamp](https://github.com/porkloin/framestamp) as the app |

Random loss is seeded, so the same `--seed` drops the same packets every time. `--help` lists the other options.

## Limitations

- Decoding is libavcodec only, in software or on VAAPI.
- Nothing is displayed. The summary estimates what a display would have shown, based on how moonlight-qt presents frames.
- Audio is received and thrown away.
- Clicks are the only input.

## Building

```sh
git submodule update --init --recursive
cmake -S client -B build && cmake --build build && ctest --test-dir build
```

`podman build -t gamestream-test-client .` builds the image, and `GTC_IMAGE=localhost/gamestream-test-client gtc` runs it. See [ARCHITECTURE.md](ARCHITECTURE.md) for how it works.

## License

GPL-3.0
