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

交给系统管理员安装时，推荐使用下面的命令（将镜像目录替换为实际路径）：

For a shared machine, give the administrator this command, replacing the mirror directory as needed:

```sh
sudo bash ./setup-tools.sh \
  --git-mirror /nfs/home/xuzhihao/workspace --local \
  --setup-alternative --setup-profile
```

`--git-mirror` 支持 URL 前缀或本地目录。URL 按 `BASE/verilator/verilator`、`BASE/OpenXiangShan/gsim` 拼接；本地目录同时支持这样的目录结构和扁平的 `BASE/verilator`、`BASE/gsim`，仓库名也可以带 `.git` 后缀。本地源可以是普通工作区或 bare 仓库，必须包含脚本指定的版本标签；未提交的修改不会被安装。脚本使用 `--no-local` 避免跨属主硬链接，并仅在读取源仓库的 Git 进程中设置 `safe.directory`，不修改全局 Git 配置。管理员仍须拥有源仓库及其父目录的读取/遍历权限，包括 NFS root squash 场景。安装结果不依赖源目录。

`--git-mirror` accepts a URL prefix or a local directory. URLs append `verilator/verilator` or `OpenXiangShan/gsim`. Local directories support both that layout and flat `BASE/verilator` and `BASE/gsim` repositories, with an optional `.git` suffix. Sources may be working trees or bare repositories and must contain the pinned tags; uncommitted changes are not installed. Cloning uses `--no-local` and scopes `safe.directory` to the process reading the source, without changing global Git configuration. The administrator still needs read/traverse access to the source and its parents, including on NFS with root squash. Installed tools do not depend on the source directory.

`--setup-alternative` 将 LLVM/JDK 的无版本后缀命令注册到 `/usr/bin`，并通过 `update-alternatives --set` 选为系统默认版本。其他用户以及 `PATH=/usr/bin:/bin` 的非交互脚本可以直接运行 `clang`、`clang++`、`llvm-profdata`、`llvm-bolt`、`java`、`javac` 等命令。该选项会切换已有的 alternatives 手动选择；遇到 `/usr/bin` 下同名的普通文件则报错，避免覆盖文件。

`--setup-alternative` registers unversioned LLVM/JDK commands in `/usr/bin` and explicitly selects them with `update-alternatives --set`. Other users and non-interactive scripts with `PATH=/usr/bin:/bin` can invoke commands such as `clang`, `clang++`, `llvm-profdata`, `llvm-bolt`, `java`, and `javac`. This changes existing manual alternatives selections; conflicting regular files in `/usr/bin` cause an error rather than being overwritten.

`--setup-profile` 另外写入 `/etc/profile.d/xs-env-llvm.sh` 和 `/etc/profile.d/xs-env-java.sh`，为后续登录设置 LLVM/JDK 的 `PATH` 和 `JAVA_HOME`。profile 不会被所有非交互进程读取，命令入口由 alternatives 提供。必须读取 `$JAVA_HOME` 的自动化脚本需显式加载 `/etc/profile.d/xs-env-java.sh`，或由启动器设置该变量。已有环境变量和排在 `/usr/bin` 前的用户命令仍可覆盖系统默认值。

`--setup-profile` additionally writes `/etc/profile.d/xs-env-llvm.sh` and `/etc/profile.d/xs-env-java.sh` for subsequent logins. Non-interactive processes do not universally load profiles; alternatives provide command access. Automation requiring `$JAVA_HOME` itself must source `/etc/profile.d/xs-env-java.sh` or have its launcher set the variable. Existing environment variables and commands earlier in `PATH` can still override system defaults.

`--local` 只下载、安装原始 Mill wrapper，跳过版本查询、预下载和 patch，首次运行 Mill 时按项目版本下载。安装仍需要 apt、apt.llvm.org、Oracle、Maven 等下载源，并非离线安装。上述选项只影响工具安装；`setup.sh` 中项目子模块的获取方式保持独立。

`--local` installs the original Mill wrapper, skipping version lookup, pre-download, and patching. Mill downloads the project version on first use. Installation still needs apt, apt.llvm.org, Oracle, and Maven; it is not an offline installer. These options apply to tool installation; project submodules fetched by `setup.sh` are configured separately.

安装子脚本在独立 Bash 进程中运行，也可以单独调用。独立调用时，通过 `GIT_MIRROR`、`SETUP_ALTERNATIVE`、`SETUP_PROFILE`、`LOCAL_INSTALL` 环境变量配置相同选项；需要公共函数的脚本会加载同目录下不可执行的 `utils.sh`。

Installers run in separate Bash processes and can also be invoked directly. Use the `GIT_MIRROR`, `SETUP_ALTERNATIVE`, `SETUP_PROFILE`, and `LOCAL_INSTALL` environment variables for standalone configuration. Scripts needing shared functions source the non-executable `utils.sh` alongside them.

```sh
GIT_MIRROR=/nfs/home/xuzhihao/workspace bash install-scripts/gsim.sh
LOCAL_INSTALL=true bash install-scripts/mill.sh
```

该脚本会从 apt.llvm.org 安装 LLVM 工具链到 `/usr/lib/llvm-VERSION`（Ubuntu 26.04 使用 LLVM 21，其余版本使用 LLVM 19），并创建 `/usr/local/llvm` 链接指向对应版本。GraalVM JDK 21 安装到 `/opt/graalvm-jdk-21`。未使用上述系统配置选项时，LLVM 命令默认带版本后缀（例如 `clang-21`）。如需使用不带版本后缀的命令，请在 profile（例如 `~/.bashrc`）中加入以下配置：

This script installs the LLVM toolchain from apt.llvm.org under `/usr/lib/llvm-VERSION` (LLVM 21 on Ubuntu 26.04 and LLVM 19 on older releases), then creates `/usr/local/llvm` as a link to the selected version. GraalVM JDK 21 is installed under `/opt/graalvm-jdk-21`. Without the system configuration options above, LLVM commands use a version suffix by default (for example, `clang-21`). To use commands without the version suffix, add the following lines to your profile (e.g. `~/.bashrc`) after running the script:

```sh
echo 'export PATH="/usr/local/llvm/bin:${PATH}"' >> ~/.bashrc
echo 'export PATH="/opt/graalvm-jdk-21/bin:${PATH}"' >> ~/.bashrc
echo 'export JAVA_HOME="/opt/graalvm-jdk-21"' >> ~/.bashrc
```

使用 `--help` 参数查看脚本的更多选项：

Use `--help` to see more options of the script:

```sh
./setup-tools.sh --help
```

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
