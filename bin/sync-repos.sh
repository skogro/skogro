#!/bin/bash
#
# sync-repos.sh - Pull latest changes for all repositories listed in repos.txt
#
# Usage: ./bin/sync-repos.sh [repos_directory]
#

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
REPOS_DIR="${1:-$PROJECT_ROOT}"
REPOS_FILE="$PROJECT_ROOT/repos.txt"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Repository Sync Script${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "Project root: ${PROJECT_ROOT}"
echo -e "Repos directory: ${REPOS_DIR}"
echo ""

if [ ! -f "$REPOS_FILE" ]; then
  echo -e "${RED}Error: ${REPOS_FILE} not found${NC}"
  exit 1
fi

read_repos() {
  local repos=()
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ -n "$line" ]] && [[ ! "$line" =~ ^[[:space:]]*# ]]; then
      repos+=("$line")
    fi
  done < "$REPOS_FILE"

  printf '%s\n' "${repos[@]}"
}

sync_repo() {
  local repo_url="$1"
  local repo_name
  repo_name="$(basename "$repo_url" .git)"
  local repo_path="$REPOS_DIR/$repo_name"

  echo -e "${YELLOW}Processing: ${repo_name}${NC}"

  if [ ! -d "$repo_path" ]; then
    echo -e "${RED}[ERR] Missing directory: ${repo_path}${NC}"
    return 1
  fi

  if [ ! -d "$repo_path/.git" ]; then
    echo -e "${RED}[ERR] Not a git repository: ${repo_path}${NC}"
    return 1
  fi

  if ! git -C "$repo_path" diff-index --quiet HEAD -- 2>/dev/null; then
    echo -e "${RED}[ERR] Uncommitted changes in ${repo_name}; skipping${NC}"
    return 1
  fi

  if git -C "$repo_path" pull --ff-only; then
    echo -e "${GREEN}[OK] Synced: ${repo_name}${NC}"
    echo ""
    return 0
  fi

  echo -e "${RED}[ERR] Failed to sync: ${repo_name}${NC}"
  echo ""
  return 1
}

mapfile -t repos_to_sync < <(read_repos)

if [ "${#repos_to_sync[@]}" -eq 0 ]; then
  echo -e "${RED}Error: No repositories configured in repos.txt${NC}"
  exit 1
fi

echo -e "${BLUE}Found ${#repos_to_sync[@]} repository(ies)${NC}"
echo ""

success_count=0
fail_count=0

for repo in "${repos_to_sync[@]}"; do
  if sync_repo "$repo"; then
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
  echo -e "${GREEN}All repositories synced successfully${NC}"
  exit 0
fi

echo -e "${YELLOW}Some repositories failed to sync${NC}"
exit 1
