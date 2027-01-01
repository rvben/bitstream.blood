# bitstream

Read H.264 and H.265 picture headers in [Blood](https://github.com/anomalyco/blood).
Give the parser one Annex B access unit at a time. It returns dimensions, slice
locations, picture order and the references a hardware decoder needs. It leaves
the compressed picture data in your buffer.

The library has no dependencies, native code or system capabilities. It also
writes parameter sets for low-latency video.

## Install

```sh
blood pkg add github:rvben/bitstream.blood@v0.1.0 --name bitstream
```

The workspace uses Blood 0.0.21. Blood is pre-alpha.

## Inspect a picture

Keep one reader per stream. Start with a keyframe and its parameter sets, then
pass subsequent pictures in decoding order. Here, `first` and `next` are byte
slices. Propagate `bitstream.Fault` from the enclosing function.

```blood
let reader = bitstream.H264.new()
let frame = bitstream.H264.frame(mut reader, first)?
let delta = bitstream.H264.frame(mut reader, next)?
```

Run [the complete example](example/main.blood) with `make example`. The first
picture is 1366 by 768 pixels. The next picture refers to it through list 0.

```text
1366x768, keyframe in slot 0
Next picture uses slot 0
```

For HEVC, use `bitstream.H265.new()` and `bitstream.H265.frame`. In either
format, a slice's `offset` and `size` address the original NAL unit, beginning
at its header. The start code is excluded. Reference lists contain indices into
`picture.references`. Unused entries contain `bitstream.NO_REFERENCE` (255).
Check that an index is below `picture.reference_count` before using it.
Each reference has a `slot` for the corresponding decoded picture.

| Fault | Meaning |
| --- | --- |
| `Bad` | Malformed data, inconsistent headers or invalid writer arguments |
| `Unsupported` | A feature or size outside this library's supported range |
| `NeedKeyframe` | A required parameter set or reference picture is missing |

If parsing or decoding fails, reset the reader with `bitstream.H264.reset(mut reader)`
or its H.265 counterpart and resume at a keyframe. Reset clears references but
keeps parameter sets. Use a fresh reader when switching streams.

## Work with individual units

`bitstream.units(data)?` returns the byte ranges between three-byte or four-byte
start codes. Empty units and trailing zero bytes are skipped. The result holds
up to 1024 units. Use this function for parameter sets alone. The frame readers
expect slices for exactly one picture, with any parameter sets before the slices.

`Bits.of(unit, skip)` reads up to the first 65536 source bytes, including the
skipped NAL header. Skip one byte for AVC and two for HEVC. It removes emulation
prevention bytes. `Writer.unit` inserts them, adds the start code and stop bit,
and clears the writer for its next unit.

## Write parameter sets

The writers describe progressive, 8-bit 4:2:0 video with limited-range BT.709
colour, one reference picture and no reordering.

```blood
let level = bitstream.h264_level(1920, 1080, 60, 20_000_000)
let avc = bitstream.h264_headers(1920, 1080, level, false)?
let (hevc_level, high) = bitstream.h265_level(1920, 1088, 60, 20_000_000)
let hevc = bitstream.h265_headers(1920, 1080, 1920, 1088, hevc_level, high)?
```

Use positive, even dimensions up to 16384 pixels per side. The last AVC argument
selects Constrained Baseline when true and High when false. HEVC uses Main.
Pass the padded HEVC dimensions to the level helper. They must be multiples of
eight and cover the visible area. Rates are frames per second and bits per second.
The level helpers use fixed tables, with AVC rates for High. They return the
highest entry when nothing fits, so they cannot certify level compliance.

## Scope and checks

This is a header parser for low-latency streams. It does not decode pixels,
demux containers or validate the compressed slice data. Convert length-prefixed
input to Annex B first. The readers support up to 512 slices per picture.
AVC handles progressive I and P slices. HEVC handles a subset of Main, without
tiles or dependent slices. Neither reader supports weighted prediction.

The implementation follows ITU-T H.264 (June 2026) and H.265 (January 2026).
Tests include header samples from VA-API on Linux and VideoToolbox on macOS.

| Command | What it checks |
| --- | --- |
| `make check` | Library boundaries, compiler checks, tests and the example |
| `make fuzz` | Randomized input for both readers, 30 seconds each by default |
| `make coremedia` | Apple Core Media reads 12 sets of generated headers on macOS |
| `make outside` | A fresh project builds against the local Git commit |
| `make installed` | A fresh project installs the published tag and runs the example |

For quick reruns, use `make test-cached TEST_DB="$HOME/.cache/blood$PWD/tests"`.
Keep this database private to one trusted checkout at a stable path.
Blood can reuse passing results for unchanged tests. `make check` runs the full suite.

## Try another compiler

From the repository root, run the checks and [example](example/main.blood)
with a specific Blood executable. Use an absolute path to the unpacked compiler.

```sh
make compat BLOOD=/path/to/blood
```

The target prints the compiler version, ignores workspace toolchain pins for this
run and reruns the tests without cached verdicts.

## Related Blood libraries

- [h264.blood](https://github.com/rvben/h264.blood) Decode progressive H.264 video into YCbCr planes in pure Blood.
- [rtsp.blood](https://github.com/rvben/rtsp.blood) Negotiate camera streams and parse RTSP, SDP and RTP packets.
- [rtc.blood](https://github.com/rvben/rtc.blood) Send media over WebRTC with an experimental transport.
- [onvif.blood](https://github.com/rvben/onvif.blood) Discover cameras, request stream URLs and control pan, tilt and zoom.
- [vision.blood](https://github.com/rvben/vision.blood) Prepare images for detection, measure motion and track objects.
- [onnx.blood](https://github.com/rvben/onnx.blood) Run float32 models with an installed copy of ONNX Runtime.
- [mqtt.blood](https://github.com/rvben/mqtt.blood) Publish events and subscribe to commands over MQTT 3.1.1.

## License

[MIT](LICENSE)
