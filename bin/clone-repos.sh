#!/bin/bash
#
# clone-repos.sh - Clone all repositories listed in repos.txt
#
# Usage: ./bin/clone-repos.sh [target_directory]
#

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TARGET_DIR="${1:-$PROJECT_ROOT}"
REPOS_FILE="$PROJECT_ROOT/repos.txt"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Repository Cloning Script${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "Project root: ${PROJECT_ROOT}"
echo -e "Target directory: ${TARGET_DIR}"
echo ""

if [ ! -f "$REPOS_FILE" ]; then
  echo -e "${RED}Error: ${REPOS_FILE} not found${NC}"
  exit 1
fi

mkdir -p "$TARGET_DIR"
cd "$TARGET_DIR"

read_repos() {
  local repos=()
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ -n "$line" ]] && [[ ! "$line" =~ ^[[:space:]]*# ]]; then
      repos+=("$line")
    fi
  done < "$REPOS_FILE"

  printf '%s\n' "${repos[@]}"
}

clone_repo() {
  local repo_url="$1"
  local repo_name
  repo_name="$(basename "$repo_url" .git)"

  echo -e "${YELLOW}Processing: ${repo_name}${NC}"

  if [ -d "$repo_name/.git" ]; then
    echo -e "${GREEN}[OK] Already cloned: ${repo_name}${NC}"
  elif [ -d "$repo_name" ]; then
    echo -e "${RED}[ERR] Directory exists but is not a git repo: ${repo_name}${NC}"
    return 1
  else
    echo -e "  Cloning ${repo_url}..."
    git clone "$repo_url"
    echo -e "${GREEN}[OK] Cloned: ${repo_name}${NC}"
  fi

  echo ""
}

mapfile -t repos_to_clone < <(read_repos)

if [ "${#repos_to_clone[@]}" -eq 0 ]; then
  echo -e "${RED}Error: No repositories configured in repos.txt${NC}"
  exit 1
fi

echo -e "${BLUE}Found ${#repos_to_clone[@]} repository(ies)${NC}"
echo ""

success_count=0
fail_count=0

for repo in "${repos_to_clone[@]}"; do
  if clone_repo "$repo"; then
    ((success_count++))
  else
    ((fail_count++))
  fi
done

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Summary${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Successful: ${success_count}${NC}"
if [ "$fail_count" -gt 0 ]; then
  echo -e "${RED}Failed: ${fail_count}${NC}"
fi
echo ""

if [ "$fail_count" -eq 0 ]; then
  echo -e "${GREEN}All repositories processed successfully${NC}"
  exit 0
fi

echo -e "${YELLOW}Some repositories failed to process${NC}"
exit 1
