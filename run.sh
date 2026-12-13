#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

JAVA_HOME_DIR="/opt/homebrew/opt/openjdk@17"
if [ -x "$JAVA_HOME_DIR/bin/javac" ]; then
  JAVAC="$JAVA_HOME_DIR/bin/javac"
  JAVA="$JAVA_HOME_DIR/bin/java"
else
  JAVAC="javac"
  JAVA="java"
fi

mkdir -p out
"$JAVAC" -encoding UTF-8 -cp "lib/postgresql-42.7.5.jar" -d out src/com/egys/*.java
exec "$JAVA" -cp "out:lib/postgresql-42.7.5.jar" com.egys.Main
