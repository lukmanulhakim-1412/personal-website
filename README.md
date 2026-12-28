# personal-website

Portfolio of Lukmanul Hakim: https://hakimdev.my.id

Hugo (extended, 0.173.1) + [PaperMod](https://github.com/adityatelange/hugo-PaperMod) as a Hugo module. Languages: EN (default, `/`) and ID (`/id/`).

## Local development

```
mise install            # hugo-extended + go (versions in mise.toml)
hugo server -D          # http://localhost:1313, -D shows drafts
hugo --gc --minify      # production build into public/
```

## Add a post or project

```
hugo new content posts/my-post/index.en.md
hugo new content projects/my-project/index.en.md
```

- Fill in the front matter, write the content, then remove `draft: true`.
- `index.id.md` is optional. Without it the page only exists in EN.
- Put images (e.g. `featured.png`) in the same folder as `index.en.md`.
- Link the project repository in the page body (see `archetypes/projects.md`).

Publish:

```
git add . && git commit -m "post: my-post" && git push
```

A push to `main` triggers a Dokploy deploy (about 1-2 minutes). You can also edit files directly on GitHub.

## Structure

- `config/_default/`: site config (`languages.*.toml` for profile and social icons, `menus.*.toml` for the top bar, `params.toml` for theme).
- `content/`: pages (`about`, `experience` incl. skills and certifications, `projects`, `posts`).
- `assets/img/`: avatar and default OG image.
- `Dockerfile` + `nginx.conf`: multi-stage build (Hugo, then non-root nginx-unprivileged, port 8080, base images pinned by digest).

## Update the theme

```
hugo mod get -u github.com/adityatelange/hugo-PaperMod
hugo mod tidy
```

PaperMod requires Hugo 0.158.0 or newer. Keep `HUGO_VERSION` in the `Dockerfile`, `mise.toml` and `.github/workflows/build.yml` in sync.

## Deploy notes

- Dokploy builds the `Dockerfile` and serves container port 8080.
- Domain in Dokploy: HTTPS off, certificate none. Cloudflare terminates TLS, and enabling HTTPS causes a redirect loop.
- Resource limits are set in Dokploy (Advanced > Resources): memory in bytes (128 MiB = `134217728`) and CPU in nanoCPUs (0.5 CPU = `500000000`). Plain values like `128m` or `0.5` are not parsed correctly.
- Dokploy applications do not expose `read_only` or `cap_drop`. Use a Compose-type app if those are needed. Without them the container still runs as non-root (uid 101).
- Local hardened run: `docker run --read-only --tmpfs /tmp --cap-drop=ALL --security-opt no-new-privileges:true -p 127.0.0.1:8080:8080 personal-website`.
