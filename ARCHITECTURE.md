# Architecture

`client/src/main.c` has the command line, the stream and the summary. Pairing, the app list and launching come from moonlight-embedded's libgamestream. Streaming is moonlight-common-c. Both are submodules.

## Simulating the network

`recvfrom` and `sendto` in moonlight-common-c are linked to wrappers in `loss.c`. Video packets are dropped after the kernel receives them and before the library sees them, so it treats them as lost on the network. This works with encrypted video too.

Packets that survive go through the queue in `queue.c`, which handles delay, reordering, duplicates and the bandwidth limit. It has its own random numbers, so turning it on doesn't change which packets get dropped.

## Decoding

`--decode hw` uses VAAPI. Unless you pick a device, it takes the GPU with the most video memory that can decode the codec, and falls back to software if none can. A hardware frame counts as decoded when `vaSyncSurface` returns.

Software decoding of a stream with one slice per frame only uses one core, which isn't enough for 4K at high frame rates. The client then falls behind and asks for keyframes, which looks like a host problem. Check `decode_ms_p95` against the frame interval, and see the keyframe causes below.

## Picture checks

Decoders hide missing references, so `corrupt=0` doesn't mean the picture was right. `--check-picture` reads the frame number that framestamp draws in the corner, draws that frame again in `pattern.c` and compares the two.

`pattern.c` has to match framestamp exactly. `test_pattern.c` checks it against hashes from framestamp, so change both together.

Some AV1 encoders, such as RDNA3's, pad 1080p to 1088 rows. Those frames are checked against their top left and counted in `picture_wrong_size`.

## Clicks

`--click-every` moves the pointer before each click. Its position encodes the click's id, as a cell in a 64x32 grid, so the app can log the same id. The first bright picture after a click is its flash. Times stop at the decoded picture and don't include a display.

Both this and clickflash use `CLOCK_MONOTONIC_RAW`, so their logs line up on the same machine.

## Clocks

To compare frame times across two machines, run `clock-serve` on the host and pass `--clock HOST` to the client. It measures the offset over NTP before and after the stream and gives its times on the host's clock. Neither machine's clock is changed.

## Output

`--json` has the summary, and `--expect` uses the same names. Most are self-explanatory. The ones that aren't:

| Field | |
|---|---|
| `missing` | Gaps in the frame numbers that reached the decoder |
| `stalls` | Gaps longer than three frame intervals |
| `recovery_frames` | P-frames sent after an invalidation. Keyframes count in `idr` instead |
| `idr_requests_*` | Keyframe requests by cause. `client_queue` and `client_decoder` are this client's own fault, not the host's |
| `ack_requested_frames` | Always 0 unless the host looks like Sunshine to moonlight-common-c |
| `display_*`, `paced_*` | The estimate of what a display would show, with moonlight-qt's V-Sync and with its frame pacer |
| `picture_recovery_corrupt_max` | The longest run of corrupt frames starting at a recovery frame or keyframe |

`--stats` writes JSON lines during the stream: one per frame, plus events such as drops, freezes, clicks and keyframe requests. [moonshine-otel](https://github.com/porkloin/moonshine-otel) reads this format. The `display` lines come after the stream ends, so read to the end of the file.

## Machine info

`probe` prints the machine's hardware, network link and GPUs as JSON, read from the kernel and VAAPI. In a container it needs `--network host --uts=host --device /dev/dri`.

## Pairing from a script

Start `pair 0000`, then send the PIN to the host with the id from `uniqueid.dat` in the keys directory. For Moonshine:

```sh
curl -X POST http://localhost:47989/submit-pin \
  -d "uniqueid=$(cat ~/.config/gamestream-test-client/uniqueid.dat)&pin=0000"
```
