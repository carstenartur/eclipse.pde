#!/usr/bin/env bash
# The 4.28 parent and target are gone from the Eclipse snapshot repositories.
# Fetch the original R4_28 inputs, then point them at the corresponding releases.
set -euo pipefail
url=https://raw.githubusercontent.com/eclipse-platform/eclipse.platform.releng.aggregator/32e73d380c0a94e99e512e90de6c0a55b385cf55
mkdir -p ../eclipse-platform-parent
cd ../eclipse-platform-parent
curl -fsSL --max-time 90 "$url/eclipse-platform-parent/pom.xml" -o parent.orig
curl -fsSL --max-time 90 "$url/eclipse.platform.releng.prereqs.sdk/eclipse-sdk-prereqs.target" -o deps.orig
check=(sha256sum)
# macOS ships a BSD sha256sum that rejects a checksum list on stdin.
if [[ $OSTYPE == darwin* ]] || ! command -v sha256sum >/dev/null; then
    check=(shasum -a 256)
fi
"${check[@]}" -c <<'DIGESTS'
a782e551a20a9f3bf69bcba3d0dd440b534317e41a56dce8f5c3d2d1aba2fd05  parent.orig
790ea1b33af3fd77277fe6d5240c825b69bc81abd0dc4743bd30c804ec5be52b  deps.orig
DIGESTS

# Tycho 4.0.0 fails to activate the p2 repository bundle during target resolution.
# ECJ 3.34.0 on Maven Central is the same 3.34.0.v20230523-1233 bundle.
# Prefer Central for the release plugins. Reference the checked target by file,
# since --update-snapshots can select a removed timestamped Maven artifact.
sed -e 's/4\.0\.0-SNAPSHOT/4.0.12/g' -e 's/3\.34\.0\.v20230523-1233/3.34.0/g' \
    -e 's|https://download.eclipse.org/eclipse/updates/4.28-I-builds|https://archive.eclipse.org/eclipse/updates/4.28/R-4.28-202306050440|g' \
    -e 's|^  <pluginRepositories>$|  <pluginRepositories><pluginRepository><id>central</id><url>https://repo.maven.apache.org/maven2</url></pluginRepository>|' \
    -e '/^          <target>$/,/^          <\/target>$/c\
          <target><file>${maven.multiModuleProjectDirectory}/../eclipse-platform-parent/eclipse-sdk-prereqs.target</file></target>' \
    parent.orig > pom.xml
grep -Fq '<file>${maven.multiModuleProjectDirectory}/../eclipse-platform-parent/eclipse-sdk-prereqs.target</file>' pom.xml
sed 's|https://download.eclipse.org/reddeer/releases/4.5.0/|https://archive.eclipse.org/reddeer/downloads/releases/4.5.0/|' \
    deps.orig > eclipse-sdk-prereqs.target
