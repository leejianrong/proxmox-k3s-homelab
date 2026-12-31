# Check the cluster

Run these from the repo on the workstation.

## Is the cluster working?

```bash { .workstation title="workstation" }
make verify
```

It checks that every node is `Ready`, and that DNS and pod traffic work from each
node. It makes a temporary namespace with one small pod per node, then deletes
it. It exits with an error if any check fails.

## Are the machines healthy?

```bash { .workstation title="workstation" }
make node-health
```

It logs in to each node and checks disk space, free memory, failed services, K3s,
the clock and whether a reboot is pending.

## Save the K3s config

```bash { .workstation title="workstation" }
make node-config
```

It asks for your `sudo` password on each node and saves the settings to
`config/k3s/nodes/`. Values that could be secret are replaced with `REDACTED`
before they leave the node. Read the files before you commit them.

## Test a tunnel from the internet

```bash { .workstation title="workstation" }
make tunnel-test
```

It prints a public address for one plain page. Open it on your phone with Wi-Fi
off. Then remove it:

```bash { .workstation title="workstation" }
make tunnel-test-down
```

This uses a Cloudflare quick tunnel, which needs no account. Use it only for
testing.
