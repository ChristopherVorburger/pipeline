# ADR 001 — Pas d'authentification dans l'app, accès protégé par Vercel

- Status: accepted
- Date: 2026-11-29
- Scope: framing

## Context

Pipeline n'a qu'un seul utilisateur, son développeur. L'app est hébergée sur Vercel (plan Hobby) et contient des données de prospection qui ne doivent pas être publiques. Le repo est public.

## Decision

Aucune authentification dans l'app. L'accès est restreint par la Deployment Protection de Vercel : méthode Vercel Authentication, périmètre All Deployments, domaine de production compris.

## Considered options

- Authentification dans l'app (lib de login, comptes, sessions) — rejected because c'est trop de code et de surface d'attaque pour un seul utilisateur.
- Barrière Basic Auth dans un middleware — rejected because c'est de la sécurité faite maison, avec un mot de passe à gérer en variable d'environnement.
- Password Protection de Vercel — rejected because elle n'est pas disponible sur le plan Hobby.
- Standard Protection de Vercel — rejected because elle laisse le domaine de production public.

## Consequences

- Seul un compte Vercel ayant les droits sur le projet peut ouvrir l'app.
- Le code ne contient aucune logique d'authentification : ne pas en ajouter sans nouvel ADR.
- Pour montrer l'app à quelqu'un, il faut un lien de partage Vercel ou ouvrir l'accès temporairement, puis le refermer.
- Avec plusieurs utilisateurs, il faudra une vraie authentification dans l'app, sûrement avec des rôles, et un ADR qui remplace celui-ci.
