# Veyr Sites

Astro monorepo for the Veyr web presence.

- `apps/web` builds the main site for `veyr.dev` and `veyr-lang.org`.
- `apps/docs` builds the docs portal for `docs.veyr.dev`.

## Development

```sh
nix develop
nub install
nub run dev:web
nub run dev:docs
```

## Build

```sh
nub run build
```
