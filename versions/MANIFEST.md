# Release source provenance

Standalone ModuleScript and demonstration LocalScript snapshots with technical documentation for each release. Historical technical prose has been editorially standardized to remove conversational and personal references. Numbered source code, demo sources, test sources and build scripts are byte-identical to their archived release copies; documentation hashes reflect the current edited text. V9–V15 additionally include modular source, portable build and test scripts. Excludes bulky Studio places, ZIP duplicates, screenshots, proof logs, and historical test-only files. Variant sources are extracted exactly from named historical places. Source records describe project provenance only.

All numbered versions V1–V15 are present. V3, V4 and V6 also retain their original pre-refinement source snapshots.

| Version | Variant | Module bytes | Module SHA-256 |
|---|---|---:|---|
| [1.0.0](v1/EtherealUI.luau) | release | 130,900 | `ec435e21fb7d380d12ed262f2057ef5b15d16bd74ff6cea5d04318e028b086f3` |
| [2.0.0](v2/EtherealUI.luau) | release | 191,873 | `d9132421b81f27e7934cc8746a6b8e48f63a6b14f68334785199e0c2d1a9d2c1` |
| [3.0.0](v3/EtherealUI.luau) | FontFix | 205,770 | `e84fbf549fc3287915aaf8abb9846538dab211f46292ff03fbd703e2ed843fb8` |
| [3.0.0](v3/original/EtherealUI.luau) | original | 205,427 | `0bf3104cb834f8d84e86999b5366bc24ff459c60af73a13a1a40262c0e18118d` |
| [4.0.0](v4/EtherealUI.luau) | Refined | 218,706 | `d19f5e2ac023c839987f6d51a93b0def07eaf4d2f370e2b8bafa1032d68b091e` |
| [4.0.0](v4/original/EtherealUI.luau) | original | 218,216 | `658ed73b48f57e1e56ba427a4679e9b282734a17e56d65ca8bda544bb40cea5c` |
| [5.0.0](v5/EtherealUI.luau) | release | 226,615 | `5597bb049ec8f6a985063c9a5e5db0cf17fd56a1efb5d1877c9690edb6aa6d03` |
| [6.0.0](v6/EtherealUI.luau) | Refined | 243,299 | `1081ddb37e959b5acd79c3bcf73d93a74110122cb10a9f790b6c779ea7731956` |
| [6.0.0](v6/original/EtherealUI.luau) | original | 233,539 | `6323f183ddfd3de0d95ad08126d12c45142a5599fe683c54f45ff70b746ec607` |
| [7.0.0](v7/EtherealUI.luau) | release | 270,097 | `88a389c5a31873830966c7def8eb63adfaf8fb81ed2ae610fdfc4959497bbe8f` |
| [8.0.0](v8/EtherealUI.luau) | release | 315,903 | `5e19210c021c91ec80a3801a7aac9252ca98d127c3532268161d60f527e4a91c` |
| [9.0.0](v9/EtherealUI.luau) | release | 318,639 | `4e3e9e5abfdef95573c3e2952cb12f16206f00eb898e45c9f548c57e65fcacac` |
| [10.0.0](v10/EtherealUI.luau) | QA2 release | 365,741 | `770565bdb9b59b531abe7c74fe9eb9be24a73adcac6b5220e517982b8df5bb86` |
| [11.0.0](v11/EtherealUI.luau) | release | 384,328 | `629789e74cc80fb375de8e27dad00f280e2336eb9830a76bb6da2ce06eb6e8ef` |
| [12.0.0](v12/EtherealUI.luau) | release | 403,195 | `56b3f92e79eb6b64a4c4cddb3ee4bd298b1c1f69b759d82b6e3996819cd84688` |
| [13.0.0](v13/EtherealUI.luau) | release | 422,104 | `0d580577c4ada2d98b2456c83b0fe0f698d9d901fd2ac1d675cc2cdb74d8d703` |
| [14.0.0](v14/EtherealUI.luau) | release | 456,328 | `2810aa71f6f3dc2fe8539b9c0b80c4fb0faadd9c84648d3d73a3a85e8306519b` |
| [15.0.0](v15/EtherealUI.luau) | release | 482,024 | `0cc75ec3398cb03b77a465f6c542b71633ee836f2a4e969668b6e3c25757f453` |

Detailed source records and demo digests are in [manifest.json](manifest.json). Supporting docs are copied from each historical version; original pre-refinement variant docs were not separately preserved. V9 README and paired-test path were adapted to work from this source-only repository without changing the release sources. All staged release files have checksums in [SHA256SUMS](SHA256SUMS).

Final V9 native QA: FULL PASS against the exact released source hash; 135 factories and extended assertions, 15 workflow stage-by-width cases and 95 text-fit samples across seven pages. See [V9 QA](v9/QA.md) for the ten-round native benchmark and verification limitations.

Final V10 native QA: FULL PASS against exact final source hash; 135 factories, zero extended/runtime failures, 103 text-fit checks across seven pages. See [V10 QA](v10/QA.md) and [paired performance](v10/Performance_V10.md).

Final V11 native QA: FULL PASS against exact final source hash; 135 factories, zero extended/runtime failures, 103 text-fit checks across seven pages. See [V11 QA](v11/QA.md) and [paired performance](v11/Performance_V11.md).

V12 QA2 and V13 scoped native QA: FULL PASS on exact production source digests, 135 factories each and zero extended/runtime failures. See [V12 QA](v12/QA.md), [V13 QA](v13/QA.md), [V12 performance](v12/Performance_V12.md), and [V13 performance](v13/Performance_V13.md).

V14 scoped native QA: FULL PASS on exact module, 137 factories, zero extended/runtime failures. Physical Ctrl+K failed in Studio despite synthetic checks; use visible search button. See [V14 QA](v14/QA.md) and [V14 performance](v14/Performance_V14.md).

V15 scoped native QA: FULL PASS on exact module, 137 factories, zero extended/runtime failures. Physical Ctrl+K/F4 delivery was not independently verified. See [V15 QA](v15/QA.md) and [V15 performance](v15/Performance_V15.md).

## Readable V15 representation

[Readable V15](v15/readable/) is a separate format-only derivative. Original releases remain byte-identical; the variant has its own checksums and verification evidence. 33 normalized instruction/constant comparisons at O0/O1/O2 and 18 structural runners passed; the pinned reproducible build and exact XML embedding passed. Native QA was not rerun for the formatting-only variant.
