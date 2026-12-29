# V15 readable source variant

Format-only derivative of the exact V15 release, using [StyLua](https://github.com/JohnnyMorganz/StyLua) **2.7.0** and the pinned [.stylua.toml](.stylua.toml). The public API, native GUI implementation, runtime version (15.0.0), and behavior are unchanged by the formatting process; the original source archive remains intact in the [parent V15 folder](../). This is not a new feature version.

| File | SHA-256 |
|---|---|
| [Standalone module](EtherealUI.luau) | `c447e0923ac636805f619f4d80781e09c783802a27d41a2ae68c55e41064fcd5` |
| [Showcase LocalScript](Demo.client.luau) | `7ba475b296df975ac749a34adeda432fd05d59596f1f071df9a7638443bc9fed` |
| [Original standalone](../EtherealUI.luau) | `0cc75ec3398cb03b77a465f6c542b71633ee836f2a4e969668b6e3c25757f453` |

The standalone module expands from 7,543 to 19,088 lines; lines longer than 110 characters decrease from 1,145 to 7. This improves reviewability, not runtime throughput.

## Use

Copy the formatted standalone module into ReplicatedStorage and the matching demo into StarterPlayerScripts. The [Developer guide](../../../docs/Developer.md) and [component references](../../../docs/README.md) apply to both V15 representations.

## Rebuild from the original sources

Install Python 3 and StyLua 2.7.0. In a temporary working copy of this directory, run the following commands (or supply a direct executable path). The formatter must report exactly version 2.7.0.

~~~sh
python3 build_readable.py stylua
python3 build_qa.py
~~~

The build script formats the ten component/demo/benchmark/QA/probe inputs, waits for a formatting fixed point, regenerates and formats the standalone module, then creates local XML showcase and benchmark places. To regenerate from the unformatted originals instead, first copy the matching ten source inputs from the parent V15 directory into the temporary copy, leaving the pinned formatter config and build scripts in place. The optional build_shortcut_probe.py creates a dedicated local hardware-input fixture. Generated places are not tracked.

## Evidence and reproduction

- [Compiler comparisons](readable_verification.json): 11 source files × three optimization levels (O0/O1/O2) with identical normalized instruction and constant comparisons. This does **not** assert identical serialized bytecode or debug line metadata.
- [Structural result](structural_verification.json): 18 runners passed against the readable source. Reuse the parent V15 tests without duplicating fixtures: copy the parent tests directory into a temporary copy of this readable variant, and run the named runners with the same Luau CLI and arguments described in the [development guide](../../../docs/Development.md). The original tests remain unchanged.
- The pinned fixed-point rebuild and strict XML source roundtrip passed; generated showcase, benchmark and combined QA file digests are recorded in the structural result JSON.
- Native QA was not rerun for the formatting-only variant. The original V15 native and performance results describe the original source, not a separate native benchmark of this variant.
