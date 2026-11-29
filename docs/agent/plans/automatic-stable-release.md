# Automatic stable releases

> Historical record. Current work: [backlog](../ROADMAP.md). Past instructions and authorizations do not apply to new work.

## Outcome

- An update to `master` builds the stable Apple TV IPA and, for a new marketing
  version, creates the matching `vX.Y.Z` GitHub Release at the built commit.
- The stable atvloadly source sees the release only after its IPA, notices
  archive and checksums are uploaded and verified. No manual tag or publish
  step is required. Manual Actions builds remain artifact-only.
- Never move an existing tag, replace published assets, promote an older
  version to Latest, or change the beta workflow.

## Implementation and validation

1. Reuse the existing stable compile/package jobs and transfer their artifact
   to a write-scoped publish job that runs only on the default-branch push.
2. Read the version and changelog from the same checkout. Publish via a draft
   only after checksum and source revision verification. Retry missing uploads
   only for this commit's automation-owned draft; reject conflicting tags,
   drafts or asset contents. A same-version merge retains its Actions artifact
   and leaves the stable release unchanged.
3. After merge, confirm **Build tvOSofaBrowse** ran on the resulting `master`
   SHA, `v2.22.2` points to that SHA, the release is Latest and not a prerelease,
   and all three asset names and checksums match. A successful run is not
   evidence of installation or playback on Apple TV.

## Checkpoint

The workflow and publisher are implemented. Before merge, no stable release,
tag, or Apple TV installation has been triggered for this change. The first
real publication needs a default-branch update, not manual dispatch or a PR run.
