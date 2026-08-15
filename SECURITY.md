# Security

## Unit hardening

The unit runs as a dedicated non-root user (`dsh`) with systemd hardening
(`NoNewPrivileges`, `ProtectSystem=strict`, `PrivateTmp`, `RestrictSUIDSGID`,
`LockPersonality`, restricted address families).

- Keep `User=dsh`; do not add `User=root` back.
- The script must be readable but **not writable** by the service user.
- For `--web` mode the harness directory must be owned by the service user and
  must not be writable by group/others:

  ```sh
  sudo chown -R dsh:dsh /opt/deepseek-harness
  sudo chmod -R u+rwX,go+rX,go-w /opt/deepseek-harness
  ```

## Supply chain

- `--npx` mode executes code downloaded from the npm registry at every start.
  It is **not pinned** to a version and there is no integrity check. If you
  rely on this mode, pin the package
  (`npx --yes @deepseek-ai/dsh@<exact-version>`) or, better, vendor the
  package and run it from disk.
- `--web` mode runs `pnpm dsh web` inside the directory given by `--path`.
  The script refuses to start when the path is relative, does not exist, is
  not owned by the service user, or is writable by group/others. There is no
  silent fallback to the network.

## Optional hardening

- If the web UI listens on a port below 1024, add
  `CapabilityBoundingSet=CAP_NET_BIND_SERVICE` and
  `AmbientCapabilities=CAP_NET_BIND_SERVICE` to the unit; otherwise drop all
  capabilities.
- `MemoryDenyWriteExecute=true` is intentionally not enabled: it breaks
  Node's JIT (V8).
- Prefer binding the web UI to `127.0.0.1` and putting an authenticated
  reverse proxy (e.g. Caddy/nginx) in front of it.
