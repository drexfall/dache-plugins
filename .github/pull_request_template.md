<!--
One kind of change per PR. A PR that mixes a new provider, a manifest edit and a script/workflow change gets closed.

-->

## Type of change

- [ ] Added a provider (`new/<provider-name>`)
- [ ] Edited a provider (`fix/<provider-name>`)
- [ ] Removed a provider
- [ ] Edited scripts
- [ ] Edited workflows
- [ ] Miscellaneous

## What and why

<!-- What does this add or fix, and why is it needed? Link the provider's API docs for every endpoint you call. -->

**Provider:**
<br>
**Version:** <!-- e.g. 1.2.3 → 1.3.0 -->
<br>
**API docs:**

<!-- Delete the sections that don't apply. -->

## New plugin

- [ ] Scaffolded with `scripts/new-plugin.sh` and no `TODO` is left in `manifest.json`
- [ ] `version` is `1.0.0`
- [ ] `tokenUrl` and `tokenHelp` point to the right page and ask for the least scopes that work
- [ ] Recorded responses for the token check and every list under `tests/responses/<host>/<path>.json`
- [ ] Added `tests/settings` if the plugin has required settings
- [ ] Status page filled in, or removed if the provider has none

## Plugin update

- [ ] Bumped `version` ([MAJOR.MINOR.PATCH](https://semver.org/)): <!-- old → new -->
- [ ] Updated or added recorded responses for anything that changed
- [ ] `hosts` and `auth` are unchanged, or the reason they had to change is explained above 

## Script or workflow change

- [ ] No manifest in this PR is touched
- [ ] Explained the performance or security problem this fixes and how it was tested

## Checks

- [ ] `scripts/check.sh` passes locally
- [ ] Every host in `hosts` belongs to the provider and is actually called
- [ ] Token placement matches the provider's documentation
- [ ] No real tokens, account IDs or personal data in the recorded responses
- [ ] I can explain every line of this change, including any parts written with AI help
- [ ] I agree to license this contribution under [CC BY-NC-SA 4.0](https://github.com/drexfall/dache-plugins/blob/main/LICENSE)
