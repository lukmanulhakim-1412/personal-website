---
title: "How this setup works: my small self-hosted server"
date: 2026-12-28
description: "Why I run a single small server with Dokploy, Cloudflare Tunnel and Tailscale, how it is hardened, and how it also runs my AI agents 24/7."
tags: ["homelab", "dokploy", "cloudflare", "tailscale", "security", "ai-agents"]
---

I run my own apps on one small server: 2 vCPU, 8 GB RAM, Ubuntu, from a regular VPS provider. It hosts a few small projects, runs my AI coding agents around the clock, and gives me a place to practice the same things I do at work, on a scale where I can break things safely. This post explains why I chose each piece, how the pieces fit together, and how I keep the whole thing locked down.

## Why this setup

I wanted four things: low cost, almost no maintenance, a small attack surface, and a deploy flow that feels like a managed platform.

| Choice | Instead of | Why |
| --- | --- | --- |
| **Dokploy** | Managed PaaS, or Kubernetes | A full Kubernetes cluster is too heavy for 8 GB of RAM and far more than I need. Dokploy runs on Docker Swarm, deploys from Git, and has a UI and an API. |
| **Cloudflare Tunnel** | Opening ports 80/443 | The server only makes outbound connections. No inbound web port is open, and the real server address is not exposed. |
| **Tailscale** | Public SSH and a public admin panel | Administration is only reachable from devices in my private network. |
| **Cloudflare** in front | Terminating TLS on the server | DNS, caching, TLS and basic DDoS protection are handled at the edge. |
| **Docker containers** | Installing apps on the host | Each app is isolated, reproducible, and easy to replace. |
| **Herdr + Kiro CLI** | A laptop session or a bare SSH shell | Agent terminals stay alive on the server, so long tasks survive disconnects and I can attach from any device. |

## How it works

There are two separate paths: one for visitors, one for me.

```
Visitors (public path)
  Browser -> Cloudflare (DNS, TLS, cache)
          -> Cloudflare Tunnel (outbound connection from the server)
          -> Traefik (reverse proxy)
          -> app container

Me (admin path)
  My device -> Tailscale (private network)
            -> SSH / Dokploy panel on the server
```

**Public path.** A visitor reaches Cloudflare, which terminates TLS. A small tunnel agent on the server keeps an outbound connection open to Cloudflare, so requests travel back through that connection to Traefik on the server. Traefik reads its routing rules from Dokploy and forwards each hostname to the right container. Because TLS ends at Cloudflare, the internal hop is plain HTTP, and I keep HTTPS off in Dokploy to avoid a redirect loop.

**Deploy flow.** I push code to GitHub. Dokploy pulls the repository, builds the image from its Dockerfile, starts the new container, and swaps traffic over once it is up. Rollbacks are a redeploy of an earlier commit.

**Admin path.** The Dokploy panel and SSH are not published to the internet. I reach them over Tailscale, which means an attacker on the public internet has nothing to connect to.

## Running AI agents 24/7

The second job of this server is to host my AI coding agents, so they keep working when my laptop is closed. Two tools do the work: **Herdr** keeps terminals alive, and **Kiro CLI** is the agent that runs inside them.

**The problem.** An agent session lives in a terminal. If that terminal belongs to an SSH connection, the session dies when the connection drops, the laptop sleeps, or I log out. Long tasks such as a deploy, a migration or a refactor should not depend on my connection.

**How it works**
- Herdr runs a small server on the machine as a user-level systemd service. Terminals it starts are owned by that server, not by my SSH session.
- User lingering is enabled, so the user's services keep running with nobody logged in, and they come back after a reboot.
- I connect over Tailscale from any device, list the live terminals, attach to one, and detach with a key combo. The program inside never notices.
- Kiro CLI runs inside those terminals. I can start a task, detach, and come back later to read what it did or answer its question. Conversations can be resumed, so a restarted agent continues with its history.
- Herdr can also drive a terminal from the outside: send text, press keys, wait until the program stops working, and read its screen. That lets one agent start and supervise another, or lets a script check on a long task.

**How the agent knows the server.** A steering file describes the machine: OS and resources, how it is reached, which tools are installed, how apps are published, and the rules it must follow. The agent also has a Dokploy MCP connection, so it can create projects, deploy applications and read build logs through the API instead of clicking in a UI.

**Guardrails.** An always-on agent needs boundaries more than a human does:
- It works as a regular user without sudo. Anything that needs root is handed back to me as a command to run.
- Its rules say never to open public ports, never to ask for secrets in chat, and to ask before deleting projects, applications, databases or volumes.
- Credentials sit in files that only the owner can read. The agent uses them, but they never appear in chat, code or logs.
- It can only be reached through the private network, like everything else on the server.

## How I hardened it

I think about it in layers, so one mistake does not expose everything.

**Network**
- The provider firewall denies all inbound traffic except what the private network needs. This is the main boundary, because Docker publishes ports by editing iptables and bypasses host firewalls such as ufw.
- Public traffic only enters through the tunnel, which is outbound-only.
- Admin access only exists on the private network.

**Host**
- SSH uses keys only. Password login and root login are disabled, only one named user is allowed, and failed attempts are limited.
- The day-to-day user has no sudo. Anything that needs root is a deliberate step I run myself.
- Security updates install automatically.
- Secrets live in files readable only by their owner, outside any Git repository, and are never pasted into chats, tickets or logs.

**Containers and images**
- Containers run as a non-root user, and their images are pinned by digest so a rebuild cannot silently pull a different base.
- Downloaded build tools are verified against published checksums.
- Each app has memory and CPU limits, so one misbehaving container cannot starve the rest.
- App ports are not published on the public interface. Traffic reaches containers only through Traefik.
- CI scans images and Dockerfiles for known vulnerabilities and bad practices before I trust them.

## What I get from it

- **Low cost.** One small VPS and free tiers of Cloudflare and Tailscale.
- **Low maintenance.** Updates are automatic, and deploys are a Git push.
- **Small attack surface.** No open inbound web ports, no public admin interfaces, non-root containers.
- **Agents that keep working.** Long tasks continue while I am offline, and I can pick them up from any device.
- **A realistic practice ground.** The pieces (reverse proxy, tunnels, private networking, image scanning, resource limits) are the same ideas I use in production work, just smaller.

## Trade-offs I accept

- **One node means no high availability.** If the server is down, so are the apps. For personal projects that is acceptable.
- **Cloudflare is a dependency.** If the tunnel or Cloudflare has an outage, public access stops, although the apps keep running.
- **Docker Swarm is less popular than Kubernetes.** It is simpler and enough for this size, but the ecosystem is smaller.
- **An always-on agent is a powerful operator.** I treat it as a trusted assistant with clear rules, not as an unattended root user, and I review what it does.

## Takeaway

The idea behind the setup is simple: keep the public surface as small as possible, put the management plane on a private network, and make every app a small, locked-down container. The combination of Dokploy, Cloudflare Tunnel and Tailscale gets me most of the way there on a single cheap server, and Herdr with Kiro CLI turns the same machine into an always-on workspace for my agents.
