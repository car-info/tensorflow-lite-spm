# tensorflow-lite-spm

Unofficial Swift Package Manager distribution of TensorFlow Lite for iOS.

Google publishes TFLite for Apple platforms via CocoaPods only — there is no
official SwiftPM package. This repo repackages Google's own prebuilt artifacts
so they can be consumed from a `Package.swift`.

Nothing is compiled here. The binaries are Google's official `TensorFlowLiteC`
xcframeworks, unmodified except for an injected `Info.plist` (see Known quirks).
The Swift sources are vendored verbatim from a pinned `tensorflow` commit.

**Current version:** TFLite `2.17.0`, tensorflow commit `ad6d8cc177d0c868982e39e0823d0efbfb95f04c`

## Usage

```swift
dependencies: [
    .package(url: "https://github.com/car-info/tensorflow-lite-spm.git", from: "2.17.0")
],
targets: [
    .target(
        name: "YourTarget",
        dependencies: [
            .product(name: "TensorFlowLite", package: "tensorflow-lite-spm")
        ]
    )
]
```

```swift
import TensorFlowLite

var options = CoreMLDelegate.Options()
options.enabledDevices = .neuralEngine
let delegates: [Delegate] = [CoreMLDelegate(options: options) ?? MetalDelegate()]
let interpreter = try Interpreter(modelPath: path, delegates: delegates)
```

A single `import TensorFlowLite` gives you `Interpreter`, `CoreMLDelegate`, and
`MetalDelegate`. CocoaPods split these across subspecs; SwiftPM has no subspecs,
so all upstream Swift sources live in one target. `CoreML`, `Metal`, and
`MetalPerformanceShaders` are linked by the package — consumers don't need to
add them.

Minimum deployment target: iOS 15.

## Repo layout

| Path | Purpose |
| --- | --- |
| `Sources/TensorFlowLite/` | Swift API, vendored from the pinned tensorflow commit |
| `Frameworks/` | **gitignored.** xcframeworks fetched by `fetch.sh` |
| `fetch.sh` | Downloads binaries + sources, patches `Info.plist` |
| `verify.sh` | Smoke test: compiles for device and simulator |

`Frameworks/` is not committed — the xcframeworks are build artifacts, published
as GitHub release assets and referenced by `.binaryTarget(url:checksum:)`. A
fresh clone must run `./fetch.sh` before building locally. Git LFS is not an
option: SwiftPM does not run `git lfs pull` when resolving a package, so
consumers would receive LFS pointer files instead of binaries.

## Upgrading to a new TFLite version

1. Edit `TFL_VERSION` in `fetch.sh`
2. `./fetch.sh` — downloads binaries + Swift sources, patches `Info.plist`.
   The tensorflow commit is read from the podspec, so it tracks the version
   automatically
3. `./verify.sh` — smoke test: both iOS destinations compile
4. In the *consumer's* manifest, temporarily switch to
   `.package(path: "../path/to/tensorflow-lite-spm")` and **run inference on a
   physical device.** The simulator does not exercise the Core ML delegate, so
   this step cannot be skipped
5. Zip each xcframework, attach to a GitHub release, and record checksums:
```bash
   TFL_VERSION=2.17.0
   for f in Frameworks/*.xcframework; do
     n=$(basename "$f" .xcframework)
     (cd Frameworks && zip -qry "$n-$TFL_VERSION.xcframework.zip" "$n.xcframework")
     echo "$n  $(swift package compute-checksum "Frameworks/$n-$TFL_VERSION.xcframework.zip")"
   done
```
6. Switch `Package.swift` binary targets back to `url:` / `checksum:`, tag, push
7. Revert the consumer to `.package(url:from:)`, then **archive and upload a
   build to TestFlight.** App Store validation checks embedded framework
   bundles; malformed ones surface here and nowhere earlier

## Known quirks

**Google's frameworks ship without an `Info.plist`.** Every embedded framework
bundle needs one, so the build fails with
`Framework ... did not contain an Info.plist`. `fetch.sh` writes a minimal one
into each slice, and skips any slice that already has a valid plist — so if
Google starts shipping their own, theirs wins.

**The binaries are dynamic frameworks.** They are embedded into
`Runner.app/Frameworks/` and loaded at runtime by dyld, not linked statically
into the executable. Do not try to repackage them as static libraries. Confirm
with:

```bash
file Frameworks/TensorFlowLiteC.xcframework/*/TensorFlowLiteC.framework/TensorFlowLiteC
```

**The Swift source list is read from the GitHub API, not hardcoded.** Upstream
adds files between releases — `SignatureRunner.swift` appeared this way — and a
hardcoded list silently produces `cannot find type ... in scope` at build time.

**Three separate C modules.** `TensorFlowLiteC`, `TensorFlowLiteCCoreML`, and
`TensorFlowLiteCMetal` are distinct binary targets because the upstream Swift
sources import them by those exact names. Renaming the binary targets breaks the
delegate files.

## License

TensorFlow is licensed under Apache 2.0. See `LICENSE`. This repo redistributes
Google's binaries and source unmodified; it claims no additional rights over them.
