# Project Z - Enemy AI Showcase

A showcase of the enemy AI developed for Project Z, an unreleased survival game that I worked on as a solo developer in Roblox Studio.

The AI supports different enemy archetypes with their own combat behaviors and properties.

## Third-party dependencies

- [SimplePath](https://github.com/ahmicy/simplepath)

## Demonstration

[Project Z - Enemy AI Showcase](https://youtu.be/GiTxA7u4LVg)

---

## Features

- State based enemy AI
- Configurable enemy behavior
- Player targeting and pursuit
- Distance based decision making
- Melee and ranged enemy archetypes
- Projectile based ranged attacks
- Stun and recovery behavior
- Enemy elimination and player reward integration

## Enemy Archetypes

### Shambler

A melee enemy that chases the player and engages in melee combat.

### Spitter

A ranged enemy that attempts to maintain distance from the player while performing ranged attacks.

## Architecture

Enemy behavior is determined by the enemy's configuration and current state.

This allows enemies to make different decisions based on their combat type and distance from the player.

## Source Code

[View Enemy AI Directory](./src/Server/)
[View Enemy Configurations](./src/Shared/EnemyStats.luau)

## Project Status

Project Z is an archived solo project that is no longer in active development.
The source code reflects my programming experience at the time and may not represent my current coding standards or approach to architecture.

Some animation and combat related issues remain in the current build.

This repository contains selected source code rather than the complete game. Some modules depend on internal systems that are not included here.
