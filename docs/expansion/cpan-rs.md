# Perl CPAN distribution

No Rust signatures changed. The Perl loader adds an explicit library file override,
optional Alien::RiceMath discovery and system discovery through FFI::CheckLib.
The archive includes licence texts, release notes and generated wrappers.

Accuracy is unchanged: all numerical calls use the existing C library. Repository
reference replays run in the gate; they skip with a reason in a standalone archive.
The archive retains uncertainty, settings, README, discovery and metadata tests.

Publication is configured for tag pushes through the cpan environment. No release
was uploaded in this task. The full project gate is reserved for merge validation.
