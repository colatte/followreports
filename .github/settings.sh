#!/bin/sh
# The GitHub settings that are not in the tree. Needs `gh` signed in as an admin
# and both branches on GitHub. Every call sets the whole state, so running it
# again changes nothing.
set -eu
repo=colatte/followreports

# Merge commits only: the commits on dev are written to tell the change.
gh api --silent -X PATCH "repos/$repo" \
  -F allow_merge_commit=true -F allow_squash_merge=false -F allow_rebase_merge=false \
  -F delete_branch_on_merge=true -F has_wiki=false

# `enforce_admins` makes the rules hold for the owner too. No approval is
# required while there is one maintainer.
for branch in main dev; do
  gh api --silent -X PUT "repos/$repo/branches/$branch/protection" --input - <<'JSON'
{
  "required_status_checks": { "strict": true, "contexts": ["Build & test"] },
  "enforce_admins": true,
  "required_pull_request_reviews": { "required_approving_review_count": 0 },
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false,
  "required_conversation_resolution": true
}
JSON
done

# SECURITY.md points here.
gh api --silent -X PUT "repos/$repo/private-vulnerability-reporting"

# A push that carries a key is refused before it becomes public.
gh api --silent -X PATCH "repos/$repo" --input - <<'JSON'
{
  "security_and_analysis": {
    "secret_scanning": { "status": "enabled" },
    "secret_scanning_push_protection": { "status": "enabled" }
  }
}
JSON

# The site and the privacy policy, from docs/. PUT only changes a site that
# already exists, and POST only creates one.
site='{ "source": { "branch": "main", "path": "/docs" } }'
echo "$site" | gh api --silent -X PUT "repos/$repo/pages" --input - 2>/dev/null ||
  echo "$site" | gh api --silent -X POST "repos/$repo/pages" --input -
