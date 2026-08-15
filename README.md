# DSH Auto Boot

Start the DeepSeek Harness web UI automatically at boot via systemd.

Curious about the design decisions, development challenges, and security trade-offs behind this feature? Check out our blog for a deep dive into the development journey and our security design.
-> [Read more](https://not-a-devstudio.github.io/jiezhu/#/blog?id=dsh_auto_boot)



## Files

| File             | Purpose                                              |
|------------------|------------------------------------------------------|
| `dsh-start.sh`   | Entry script run by systemd                          |
| `dsh-web.service`| systemd unit that runs `dsh-start.sh` at boot        |

## What the setup does

The installation below uses `sudo` to perform privileged system changes. In
short, it:

1. creates a dedicated non-root system user `dsh` to run the service;
2. installs `dsh-start.sh` into `/usr/local/bin`;
3. installs Node.js for the `dsh` user via nvm;
4. registers `dsh-web.service` with systemd;
5. starts the service and enables it to run at boot.

## Audit by your own agent

copy instruction bellow and send to your agent:
```
carefully audit files and scripts in https://github.com/not-a-devstudio/dsh-auto-boot
```

if your agent reports any security issues, you can try to harden by your agent or commit your issue/PR.

## Installation

### 1. Create the service user

```sh
sudo useradd --system --create-home --shell /bin/bash dsh
sudo passwd -l dsh
```

### 2. Install the script

```sh
sudo install -m 755 dsh-start.sh /usr/local/bin/dsh-start.sh
```

### 3. Node.js / nvm for the service user

The script sources `$HOME/.nvm/nvm.sh` of the service user
(`/home/dsh/.nvm`). Install node for that user:

```sh
# you can change the version of nvm to install
sudo -u dsh HOME=/home/dsh bash -c \
  'curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash'
sudo -u dsh HOME=/home/dsh bash -c \
  'nvm install --lts && nvm alias default lts/*'
```

If node lives elsewhere, point the script at it with the `DSH_NVM_DIR`
environment variable (add `Environment=DSH_NVM_DIR=/opt/node` to the unit).

### 4. Configure the unit

Edit `dsh-web.service` and set `ExecStart` to the mode you want. See
[Usage](#usage) for how each mode works.

For `--web` mode the harness directory must be owned by the service user and
must not be writable by group/others:

```sh
sudo chown -R dsh:dsh /opt/deepseek-harness
sudo chmod -R u+rwX,go+rX,go-w /opt/deepseek-harness
```

### 5. Install and start

```sh
sudo install -m 644 dsh-web.service /etc/systemd/system/dsh-web.service
sudo systemctl daemon-reload
sudo systemctl enable --now dsh-web.service
```

### Verify

```sh
systemctl status dsh-web.service
journalctl -u dsh-web.service -f
```

## Usage

The `dsh-start.sh` script supports two modes:

| Mode                 | Behaviour                                              |
|----------------------|--------------------------------------------------------|
| `--npx` (default)    | Runs `npx --yes @deepseek-ai/dsh web`; downloads the package from npm at start, no local checkout required |
| `--web --path <dir>` | Runs `pnpm dsh web` inside the given harness checkout   |

To switch mode, edit `ExecStart` in `dsh-web.service`, then reload:

```sh
sudo systemctl daemon-reload
sudo systemctl restart dsh-web.service
```

For more options, run the script directly:

```sh
/usr/local/bin/dsh-start.sh --help
```

## Security

See [SECURITY.md](SECURITY.md) for security notes and hardening guidance.
