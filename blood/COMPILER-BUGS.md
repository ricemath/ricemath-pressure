# Blood compiler and tool reports

For Blood developers: collect standalone reproducers of compiler and tool faults found during this port.
For Blood developers: distinguish language limitations from suspected faults and record verified workarounds.

Each report section must contain these parts:

- A short title and classification (suspected fault or language limitation).
- Minimized complete source and its complete `package.blood`.
- Exact commands, run in a fresh work copy without the compiler store.
- Full `blood --version` output, OS version and architecture.
- Expected output and full actual output, with identifying paths removed.
- Workaround, useful experiments and input or source sizes where relevant.

No compiler or tool fault has been confirmed in the foundation port.
Borrowed strings must be cloned when stored in owned error fields; this follows the documented ownership rules.
