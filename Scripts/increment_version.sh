#!/bin/bash

ADYEN_SDK_VERSION_PATH='./Adyen/Helpers/AdyenSdkVersion.swift'
ADYEN_README_PATH='./README.md'
ADYEN_AGENTS_PATH='./AGENTS.md'
VERSION_PATTERN='[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z]+\.[0-9]+)?'
CURRENT_VERSION=`agvtool mvers -terse1`
CURRENT_BUILD=`agvtool vers -terse`

echo ""
echo "Current Version: ${CURRENT_VERSION} (${CURRENT_BUILD})"
echo ""

NEW_VERSION=$1

if [ -n "$NEW_VERSION" ]
then
  agvtool new-marketing-version $NEW_VERSION
  agvtool next-version # Bumping build number

  sed -i '' -e 's/\(public let adyenSdkVersion: String = "\)[^"]*/\1'$NEW_VERSION'/' $ADYEN_SDK_VERSION_PATH

  # Versioned links and version mentions in the public docs. Links to other major versions are kept.
  SAME_MAJOR_VERSION_PATTERN="${NEW_VERSION%%.*}\.[0-9]+\.[0-9]+(-[A-Za-z]+\.[0-9]+)?"
  DOCS_SED_ARGS=(-i '' -E
    -e 's#(https://adyen\.github\.io/adyen-ios/)'$SAME_MAJOR_VERSION_PATTERN'/#\1'$NEW_VERSION'/#g'
    -e 's#(https://github\.com/Adyen/adyen-ios/blob/)'$SAME_MAJOR_VERSION_PATTERN'/#\1'$NEW_VERSION'/#g'
    -e 's#(Specify the version to be at least `)'$VERSION_PATTERN'`#\1'$NEW_VERSION'`#g')
  sed "${DOCS_SED_ARGS[@]}" $ADYEN_README_PATH $ADYEN_AGENTS_PATH
  find ./guides/v6 ./*.docc ./*/*.docc -name '*.md' -exec sed "${DOCS_SED_ARGS[@]}" {} +
fi

CURRENT_VERSION=`agvtool mvers -terse1`
CURRENT_BUILD=`agvtool vers -terse`

echo "New Version:     ${CURRENT_VERSION} (${CURRENT_BUILD})"
echo ""

echo "### New Version: ${CURRENT_VERSION} (${CURRENT_BUILD})" >> $GITHUB_STEP_SUMMARY
