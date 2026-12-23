XiangShan Frontend Develop Environment
==================

[![CI](https://github.com/OpenXiangShan/xs-env/actions/workflows/main.yml/badge.svg)](https://github.com/OpenXiangShan/xs-env/actions/workflows/main.yml)

# TLDR

使用以下脚本来布署香山开发环境，**部署脚本只需运行一次.**：

This script will setup XiangShan develop environment automatically. Note that `./setup-tools.sh` and `setup.sh` only need to be run **ONCE**.

```sh
git clone https://github.com/OpenXiangShan/xs-env
cd xs-env
sudo -s ./setup-tools.sh # use apt to install dependencies, you may modify it to use different pkg manager
source setup.sh # prepare tools, test develop env using a small project
```

| 选项 / Option | 用途 / Purpose |
| --- | --- |
| `--target TOOL` | 只安装指定工具；可选值见 `--help`。Install one tool; see `--help` for targets. |
| `--git-mirror BASE` | 从 URL 前缀或本地目录获取 Verilator、GSIM。Clone Verilator and GSIM from a URL prefix or local directory. |
| `--local` | 安装原始 Mill wrapper，首次运行时下载项目所需版本。Install the original Mill wrapper; download the project version on first use. |
| `--setup-alternative` | 用 `update-alternatives` 将 LLVM/JDK 设为 `/usr/bin` 下的默认命令，覆盖已有选择；同名普通文件会导致报错。Select LLVM/JDK as the default commands in `/usr/bin`, replacing existing alternatives selections; conflicting regular files cause an error. |
| `--setup-profile` | 为后续登录配置 LLVM/JDK 的 `PATH` 和 `JAVA_HOME`。Set LLVM/JDK `PATH` and `JAVA_HOME` for subsequent logins. |
| `--cleanup` | 新工具安装成功后清除旧的 apt 工具包，保留新安装的 LLVM 版本。Purge old apt tool packages after installation succeeds, retaining the new LLVM release. |
| `--cleanup-only` | 只清除 apt 工具包，不安装新工具。Purge apt tool packages without installing replacements. |

清理支持 LLVM/Clang 和 OpenJDK，同时清理旧 alternatives 和失效链接；其他没有清理脚本的目标会跳过。`--cleanup-only --target llvm` 会清除全部 apt 安装的 LLVM/Clang 工具版本，保留共享库。若清理会连带卸载其他应用，脚本会停止。更新和清理不是原子事务，运行中的构建仍可能受影响。

Cleanup supports LLVM/Clang and OpenJDK, including old alternatives and broken links; targets without cleanup scripts are skipped. `--cleanup-only --target llvm` purges every apt-installed LLVM/Clang tool version, retaining shared libraries. Cleanup stops if apt would also remove other applications. Updates and cleanup are not atomic; running builds may be affected.

镜像 URL 按 `BASE/verilator/verilator`、`BASE/OpenXiangShan/gsim` 拼接。本地目录还支持 `BASE/verilator`、`BASE/gsim`，仓库名可带 `.git` 后缀。源仓库须包含指定版本的标签，管理员须有读取权限；未提交的修改不会被安装。安装仍需联网下载 apt 包、JDK、Mill 等，`--local` 不代表离线安装。这些选项不影响 `setup.sh` 获取项目子模块。

Mirror URLs append `verilator/verilator` or `OpenXiangShan/gsim`. Local directories also support flat `BASE/verilator` and `BASE/gsim` repositories, with an optional `.git` suffix. Sources must contain the pinned tags and be readable by the administrator; uncommitted changes are not installed. Installation still needs network access for apt packages, JDK, Mill, and other downloads; `--local` does not enable offline installation. These options do not affect project submodules fetched by `setup.sh`.

LLVM 22 安装到 `/usr/lib/llvm-22`，并通过 `/usr/local/llvm` 访问；GraalVM JDK 21 安装到 `/opt/graalvm-jdk-21`。不使用上述 `--setup-alternative` 系统配置选项时，将以下内容加入 `~/.bashrc`：

LLVM 22 is installed under `/usr/lib/llvm-22`, linked from `/usr/local/llvm`; GraalVM JDK 21 is installed under `/opt/graalvm-jdk-21`. Without the system configuration options above (i.e. `--setup-alternative`), add these lines to the user's `~/.bashrc`:

```sh
export PATH="/usr/local/llvm/bin:/opt/graalvm-jdk-21/bin:${PATH}"
export JAVA_HOME="/opt/graalvm-jdk-21"
```

非交互脚本不一定加载 profile。需要 `$JAVA_HOME` 时，显式加载 `/etc/profile.d/xs-env-java.sh`，或在脚本中设置该变量。用户自己的 `PATH` 和环境变量仍可覆盖系统默认值。

Non-interactive scripts may not load profiles. If a script needs `$JAVA_HOME`, source `/etc/profile.d/xs-env-java.sh` or set the variable explicitly. User `PATH` and environment settings can still override system defaults.

默认安装包含 GRHSIM，但要求 Python 3.10 或更新版本；Ubuntu 20.04 默认跳过。

The default setup includes GRHSIM when Python 3.10 or newer is available; Ubuntu 20.04 skips it by default.

由于香山 `master` 分支更新频繁，此仓库中的 submodule 默认追踪香山主线分支上的一个稳定提交，**并不是香山及其他工具的最新版本**。要更新各子仓库到最新版本，可以运行:

Due to the frequent updates of the Xiangshan `master` branch, the submodule in this repo tracks a stable commit on the Xiangshan master branch by default, **not the latest version of Xiangshan and the other tools**. To update each submodule to the latest version, run:

```sh
source update-submodule.sh
```

**环境部署成功后，每次要使用开发环境时，只需使用以下命令配置环境变量**：

After XiangShan Develop Environment setup, use the following script **every time** before using XiangShan Develop Environment.

```sh
cd xs-env
source ./env.sh # setup XiangShan environment variables
```

# Document

详细使用方式请参考完整文档:

For further instructions, see:

[XiangShan Frontend Develop Environment Document](https://docs.xiangshan.cc/zh-cn/latest/tools/xsenv/)
