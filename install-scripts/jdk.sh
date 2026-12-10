# Install GraalVM JDK

set -euo pipefail

source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/utils.sh"

JDK_VERSION=21 # do not change this unless tested, XiangShan does not compile with JDK 25 yet

# GraalVM has better performance than openjdk,
# so install it instead of apt openjdk.
echo "Installing GraalVM JDK ${JDK_VERSION}..."

case "$(uname -m)" in
    x86_64) ARCH="linux-x64" ;;
    aarch64) ARCH="linux-aarch64" ;;
    *) echo "Unsupported architecture for GraalVM JDK: $(uname -m)"; exit 1 ;;
esac

WORKDIR="$(mktemp -d)"
trap 'rm -rf -- "${WORKDIR}"' EXIT
cd "${WORKDIR}"

curl -LjO --fail --retry 3 "https://download.oracle.com/graalvm/${JDK_VERSION}/latest/graalvm-jdk-${JDK_VERSION}_${ARCH}_bin.tar.gz"
install -d -m 0755 "/opt/graalvm-jdk-${JDK_VERSION}"
tar -xzf "graalvm-jdk-${JDK_VERSION}_${ARCH}_bin.tar.gz" \
    -C "/opt/graalvm-jdk-${JDK_VERSION}" --strip-components=1

if [ "${SETUP_ALTERNATIVE:-false}" != true ] && [ "${SETUP_PROFILE:-false}" != true ]; then
    echo "Hint: please add the following lines to your ~/.bashrc or ~/.zshrc to use GraalVM JDK ${JDK_VERSION}:"
    echo 'export PATH="/opt/graalvm-jdk-'${JDK_VERSION}'/bin:${PATH}"'
    echo 'export JAVA_HOME="/opt/graalvm-jdk-'${JDK_VERSION}'"'
else
    setup_tool_environment java "/opt/graalvm-jdk-${JDK_VERSION}/bin" "$((JDK_VERSION * 100))"
fi
