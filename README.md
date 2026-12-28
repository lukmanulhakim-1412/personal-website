# personal-website

Portfolio of Lukmanul Hakim: https://hakimdev.my.id

Hugo (extended, 0.173.1) + [Blowfish](https://blowfish.page) v3 as a Hugo module. Languages: EN (default, `/`) and ID (`/id/`).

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
- Project card for a GitHub repo: `{{< github repo="lukmanulhakim-1412/repo-name" >}}`.

Publish:

```
git add . && git commit -m "post: my-post" && git push
```

A push to `main` triggers a Dokploy deploy (about 1-2 minutes). You can also edit files directly on GitHub.

## Structure

- `config/_default/`: site config (`languages.*.toml` for author info, `menus.*.toml` for menu, `params.toml` for theme).
- `content/`: pages (`about`, `experience`, `skills`, `projects`, `homelab`, `contact`, `posts`).
- `assets/img/`: avatar and default OG image.
- `Dockerfile` + `nginx.conf`: multi-stage build (Hugo, then non-root nginx-unprivileged, port 8080, base images pinned by digest).

## Update the theme

```
hugo mod get -u github.com/nunocoracao/blowfish/v3
hugo mod tidy
```

Blowfish declares a supported Hugo version range. Keep `HUGO_VERSION` in the `Dockerfile`, `mise.toml` and `.github/workflows/build.yml` in sync and within that range.

## Deploy notes

- Dokploy builds the `Dockerfile` and serves container port 8080.
- Domain in Dokploy: HTTPS off, certificate none. Cloudflare terminates TLS, and enabling HTTPS causes a redirect loop.
