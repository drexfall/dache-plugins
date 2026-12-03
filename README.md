<div align="center">

  <h1 align="center">dache-plugins</h1>

  <p align="center">
    <strong>official plugin provider repository for <a href="https://github.com/drexfall/dache">dache</a></strong>
   
  </p>
</div>

## What is a plugin?

A plugin is a JSON manifest (or a JSON file, put simply) which allows dache to call APIs of a specific provider.

It is a definition of the following three major points:

- the hosts it may call
- how may the APIs be called
- how will the responses be interpreted inside dache

## What is in a plugin?

```
├── plugins/
│   └── <id>/                 unique identifier for plugin
│       ├── manifest.json     the definition itself
│       └── tests/            (optional)
│           ├── responses/    recorded API responses, <host>/<path>.json
│           └── settings      custom inputs required for the tests
├── CLI_VERSION               plugin-cli release CI uses
└── scripts/                  what CI runs
```

## Adding a new plugin

1.  Create a new branch off `main` following the pattern: `new/<provider-name>`
2.  Use the `new-plugin` script to scaffold a plugin.

    ```bash
    scripts/new-plugin.sh <provider-id> --name "Provider Name" --host api.provider.com --auth bearer --cap SERVERS,DNS
    ```

    _It writes plugins/provider-id/manifest.json with version set to 1.0.0_

3.  Replace every `TODO` in `plugins/<id>/manifest.json` (request URLs, `items` paths, field mappings, the token check, `tokenUrl`/`tokenHelp` and the status page). See the [plugin writing guide](https://dache.drexfall.com/docs/how-to-write-a-plugin).
4.  Record API responses with your manifest file:
    - Save one response for the token check and one for each list at `plugins/<id>/tests/responses/<host>/<path>.json`.
    - If the plugin has some custom setting required, add `plugins/<id>/tests/settings` in a `key=value` format.

## Updating an existing plugin

1. Create a new branch off `main` following the pattern: `fix/<provider-name>`
2. Make your changes based on the [plugin updating guide](https://dache.drexfall.com/docs/how-to-update-a-plugin).
3. Bump `version` in your manifest depending on the severity of the update based on [MAJOR.MINOR.PATCH](https://semver.org/) versioning.

<details>
<summary>Example</summary>
<br>
Assume the current version of a manifest to be 1.2.3. This means 
major version = 1
minor version = 2
patch version = 3

- Addition or removal of a provider bumps the major version to 2 and resets minor and patch. So the new version should be 2.0.0
- Change within a provider shifts the minor version 3, resetting patch version. So the new version should be 1.3.0
- Bug fixes, spelling errors, and other miscellaneous changes increase patch version to 1.2.4

</details>

## Pushing Changes

After making desired changes, check everything locally (needs Java 17+):
`scripts/check.sh`

This validates every manifest, runs the tests and builds an unsigned index. Once done, open a pull request to be merged with `main`. GitHub pre-fills the body from the [PR template](./.github/pull_request_template.md): keep the sections that apply to your change and tick each box.

The [verify workflow](./.github/workflows/verify.yml) runs a verification for all manifests using Github Actions (similar to the local `./check.sh`)

There are some points to keep in mind before pushing:

- Every host in `hosts` should belong to the provider and **must** be needed
- The token placement should strictly match the provider's documentation
- A change to `hosts` or `auth` will always prompt users to reverify the plugin. Hence, make sure to only edit them when absolutely necessary

## Publishing

Merging to `main` runs the [publish workflow](./.github/workflows/publish.yml): it checks everything yet again, builds `index.json`, signs it, and force-pushes the result to the `index` branch, which contains just three items:

- **index.json** - a summary of all plugins, versions, SHA-256 of each manifest, hosts, auth, capabilities
- **index.json.sig** - base64 signature of index.json's content
- **plugins directory** - individual provider manifests

The same run deploys those files to GitHub Pages, which serves them as they are on the registry's custom domain.

The official dache plugin registry is [registry.dache.drexfall.com](https://registry.dache.drexfall.com). Under no circumstances will this URL change without an article or an update.

## Contribution

AI contribution is acceptable given the developer is able to verify and explain their changes. Read more about [drexfall's stand on AI Development](https://blogs.drexfall.com/)

Changes to the scripts/workflows are not acceptable in normal circumstances. Exception can be made if Linus Torvalds pushes a fix himself.

If you _have_ to make a performance or security enhancement to the scripts or workflow, don't combine your fixes with a manifest edit.

PRs mixing manifest edits with provider addition or with script changes will be outright rejected.

## License

Licensed under [CC BY-NC-SA 4.0](LICENSE).

You can essentially use, copy and modify these manifests for personal and other non-commercial work. You can't sell them, bundle them into a paid registry or product and redistribute it commercially. If you share a modified version, it has to carry the same license and credit this repo.

## Sponsors

This repository is brought to you by extreme boredom
