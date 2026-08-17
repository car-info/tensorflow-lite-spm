// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TensorFlowLite",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "TensorFlowLite", targets: ["TensorFlowLite"])
    ],
    targets: [
        .binaryTarget(
            name: "TensorFlowLiteC",
            url:
                "https://github.com/car-info/tensorflow-lite-spm/releases/download/binaries-2.17.0/TensorFlowLiteC-2.17.0.xcframework.zip",
            checksum: "d121af3d7b7bcce8607ecd3283f6a72d5bc7c04d8a76ccf89320cadffe14c72e"
        ),
        .binaryTarget(
            name: "TensorFlowLiteCCoreML",
            url:
                "https://github.com/car-info/tensorflow-lite-spm/releases/download/binaries-2.17.0/TensorFlowLiteCCoreML-2.17.0.xcframework.zip",
            checksum: "552c9fc78606f6546a6a51e48c9f6c300d60d6bdfb74070007c47beee4f05295"
        ),
        .binaryTarget(
            name: "TensorFlowLiteCMetal",
            url:
                "https://github.com/car-info/tensorflow-lite-spm/releases/download/binaries-2.17.0/TensorFlowLiteCMetal-2.17.0.xcframework.zip",
            checksum: "d80aba146f671392c0ffd958a0727630d0896f2520902a3e8a70a8f9a4704b35"
        ),
        .target(
            name: "TensorFlowLite",
            dependencies: [
                "TensorFlowLiteC",
                "TensorFlowLiteCCoreML",
                "TensorFlowLiteCMetal",
            ],
            resources: [.copy("PrivacyInfo.xcprivacy")],
            linkerSettings: [
                .linkedLibrary("c++"),
                .linkedFramework("CoreML"),
                .linkedFramework("Metal"),
                .linkedFramework("MetalPerformanceShaders"),
            ]
        ),
    ]
)
