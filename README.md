# omp-rpg

A self-hosted GTA San Andreas multiplayer RPG server built on [open.mp](https://open.mp). Runs on a Debian VM provisioned via Terraform on a home Proxmox server.

---

## Stack

- **Server:** open.mp 1.5.8 (backwards compatible with SA-MP 0.3.7 clients)
- **Language:** Pawn
- **Database:** MariaDB
- **Plugins:** MySQL R41-4, sscanf 2.13.8, streamer 2.9.6
- **Host:** Debian 13 VM on Proxmox (see [homelab repo](https://github.com/yeghia-s/homelab))

---

## Features

### Account System
- Registration and login with password hashing (SHA-256)
- Player data persisted to MariaDB on disconnect

### Classes
- **Civilian** — neutral class, standard paycheck
- **Police Officer** — higher paycheck, can arrest criminals
- **Criminal** — can rob, accumulates wanted stars

### Economy
- Cash and bank balance saved per account
- `/deposit [amount]` — deposit cash to bank
- `/withdraw [amount]` — withdraw from bank
- `/stats` — view your class, cash, bank, and score
- Paychecks issued every 5 minutes based on class

### Admin Commands
- `/givemoney [playerid] [amount]` — give cash to a player (admin only)

---

## Project Structure
```
omp-server/
├── gamemodes/
│   └── myrpg.pwn       # Main gamemode source
├── qawno/
│   └── include/        # Pawn includes (YSI, sscanf, streamer)
└── compile.sh          # Compile and deploy script
```

---

## Development

Compile and deploy:
```bash
cd ~/omp-server
./compile.sh
sudo systemctl restart omp
```

The server runs as a systemd service (`omp.service`) and starts automatically on boot.

---

## Roadmap

- [x] Account system (register/login/save)
- [x] Classes (Civilian, Police, Criminal)
- [x] Economy (cash, bank, paychecks)
- [x] Admin commands
- [ ] Wanted system
- [ ] Arrest system
- [ ] Factions
- [ ] Properties
- [ ] NPC shopkeepers

---

## Related

- [Homelab infrastructure](https://github.com/yeghia-s/homelab)
