# Repro: `@embroider/macros` template macros in a v2 addon break in classic ember-cli apps

A v2 addon can use `@embroider/macros` in its templates (`{{macroGetOwnConfig}}`, `{{macroCondition}}`, …). These macros are evaluated when the addon is consumed by an Embroider 3 (webpack) or Vite app. They are **not** evaluated when a classic ember-cli app consumes the addon through **ember-auto-import 2.x**. JS macros (`getOwnConfig()`) in the very same file still work.

## Cause

ember-auto-import transpiles v2 addons with its own babel config, built in `Package#cleanBabelConfig()` (`ember-auto-import/js/package.js`, 2.13.1):

```js
[
  require.resolve('babel-plugin-ember-template-compilation'),
  {
    // As above, we present the AST transforms in reverse order
    // transforms: [...pluginInfo.plugins].reverse(),      <-- commented out
    compilerPath: require.resolve(templateCompilerPath),
    enableLegacyModules: [ /* ... */ ],
  },
],
// ...
...macrosConfig.babelPluginConfig(),                       <-- JS macros only
```

The JS macros babel plugin is added, but the macros **template** AST transforms (`MacrosConfig.transforms()`) are never passed to `babel-plugin-ember-template-compilation`. A v2 addon's templates are compiled at that point (the addon's published `dist/` still contains `precompileTemplate("… {{macroGetOwnConfig "flavor"}} …")`), so the macros are left unevaluated. In a strict-mode (`.gjs`) template, the build then fails:

```
ERROR in ../../addon/repro-addon/dist/components/macro-probe.js
Module build failed (from …/babel-loader/lib/index.js):
SyntaxError: …/addon/repro-addon/dist/components/macro-probe.js: Attempted to resolve a component or helper
in a strict mode template, but that value was not in scope: macroGetOwnConfig
```

## Layout

| Path | What | Build | Result |
|---|---|---|---|
| `addon/repro-addon` | v2 addon (`@embroider/addon-blueprint` 4.1.2, rollup), one `.gjs` component | — | `dist/` keeps the template macros unevaluated, as intended |
| `apps/classic` | classic app (`@ember-tooling/classic-build-app-blueprint` 6.12) | ember-cli + **ember-auto-import 2.13.1** | ❌ build error above |
| `apps/embroider-webpack` | same classic blueprint + `maybeEmbroider` (`USE_EMBROIDER=true`) | Embroider 3 (`@embroider/compat` 3.9.4, `@embroider/webpack` 3.2.3) | ✅ 4/4 |
| `apps/vite-app` | `ember new` default app (6.12) | `@embroider/vite` | ✅ 4/4 |

All apps pin ember-source 6.12.1 and ember-cli 6.12.0. `pnpm-workspace.yaml` overrides `ember-auto-import` to 2.13.1 and `@embroider/macros` to 1.21.4.

The addon component ([macro-probe.gjs](addon/repro-addon/src/components/macro-probe.gjs)):

```gjs
import { getOwnConfig } from '@embroider/macros';
const jsFlavor = getOwnConfig()?.flavor;

<template>
  <span data-test-js-config>{{jsFlavor}}</span>
  <span data-test-hbs-config>{{macroGetOwnConfig "flavor"}}</span>
  {{#if (macroCondition (macroGetOwnConfig "enabled"))}}
    <span data-test-hbs-condition>enabled</span>
  {{else}}
    <span data-test-hbs-condition>disabled</span>
  {{/if}}
</template>
```

Every app sets the addon's config in `ember-cli-build`:

```js
'@embroider/macros': {
  setConfig: { 'repro-addon': { flavor: 'from-app', enabled: true } },
},
```

The addon sets no defaults, so a rendered `from-app` proves that the **app's** config was used. Each app has the same test file, `tests/integration/macro-probe-test.gjs`, which asserts the JS macro (the control), `macroGetOwnConfig` and `macroCondition`.

## Run

Requires Node ≥ 20.19, pnpm 11 and Chrome.

```sh
pnpm install
pnpm test                       # builds the addon, then tests every app (--no-bail)
pnpm test:classic               # ❌ fails
pnpm test:embroider-webpack     # ✅
pnpm test:vite-app              # ✅
```

## CI

[.github/workflows/ci.yml](.github/workflows/ci.yml) runs each app's tests twice: once without and once with the candidate ember-auto-import patch (a 3 × 2 matrix). Only **classic (without EAI patch)** is expected to fail, so a red run is the expected state while the bug exists.

## Exploring fixes in ember-auto-import (`pnpm patch`)

### Try the candidate fix

[patches/candidates/ember-auto-import@2.13.1.patch](patches/candidates/ember-auto-import@2.13.1.patch) passes the macros template transforms to `babel-plugin-ember-template-compilation`, wired to the same `MacrosConfig` instance as the JS plugin:

```js
const { plugins: macroTemplateTransforms, setConfig: setMacroTemplateConfig } =
  node_1.MacrosConfig.transforms();        // node_1 = require('@embroider/macros/src/node')
setMacroTemplateConfig(macrosConfig);
// …
transforms: macroTemplateTransforms,
```

It is **not registered by default**, so the repo reproduces the bug as checked in. To enable it:

1. In `pnpm-workspace.yaml`, uncomment:
   ```yaml
   patchedDependencies:
     ember-auto-import@2.13.1: patches/candidates/ember-auto-import@2.13.1.patch
   ```
2. `pnpm install && pnpm clean:cache && pnpm test:classic`. With the patch, the classic app passes 4/4.

To disable it, comment the entry out again and run `pnpm install && pnpm clean:cache`.

### Write your own fix

```sh
pnpm patch ember-auto-import@2.13.1 --edit-dir /tmp/eai-patch
# edit /tmp/eai-patch/js/package.js  (cleanBabelConfig)
pnpm patch-commit /tmp/eai-patch    # writes patches/ember-auto-import@2.13.1.patch + registers it
pnpm clean:cache && pnpm test:classic
```

To keep an experiment around without applying it, move the patch file into `patches/candidates/` and remove the `patchedDependencies` entry that `patch-commit` added. `pnpm clean:cache` removes the apps' `node_modules/.cache`, `dist` and `tmp` directories as a precaution, so that cached babel output from a previous attempt cannot hide a change.
