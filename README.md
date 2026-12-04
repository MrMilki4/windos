# WindOS

**WindOS** — современный Linux-дистрибутив для десктопа, созданный на базе Arch Linux с окружением Cinnamon. Интерфейс в стиле Windows, надежная файловая система btrfs со снапшотами, удобный инсталлятор Calamares.

## Особенности

| Компонент | Выбор | Почему |
|-----------|-------|--------|
| **База** | Arch Linux (rolling) | Всегда свежее ПО, AUR, минимализм |
| **DE** | Cinnamon 6.x | Классический UX как в Windows 7/10, GTK3, апплеты |
| **FS** | btrfs + zstd:1 | Снапшоты, сжатие, самовосстановление, subvolumes |
| **Boot** | GRUB (BIOS+UEFI) | Максимальная совместимость, Secure Boot ready |
| **Снапшоты** | snapper + grub-btrfs + timeshift-autosnap | Автоснапшоты перед обновлениями, откат из GRUB |
| **Инсталлятор** | Calamares (кастомизирован) | Проверенный, модульный, Qt, OEM-режим |
| **Сборка** | mkosi | Декларативная, репродуцируемая, изолированная |
| **Пакеты** | pacman + свой репо | Быстрый, надежный, свой брендинг/настройки |

## Быстрый старт (сборка ISO)

### Требования
- Linux с systemd (Arch, Fedora, Debian 12+, Ubuntu 22.04+)
- `mkosi` ≥ 20
- `podman` или `docker` (для сборки без root) **или** root-доступ
- 20+ GB свободного места, 8+ GB RAM

### Установка mkosi
```bash
# Arch
sudo pacman -S mkosi

# Fedora
sudo dnf install mkosi

# Debian/Ubuntu
sudo apt install mkosi
# или свежая версия:
pipx install mkosi
```

### Сборка
```bash
git clone https://github.com/yourname/windos.git
cd windos

# Вариант 1: Через скрипт (автоопределяет podman/docker/root)
sudo ./build.sh

# Вариант 2: Ручной mkosi (нужен root)
sudo mkosi --force --with-network --with-build-script=mkosi.build

# Вариант 3: В podman (без root, если пользователь в группе podman)
mkosi --force --with-network --with-build-script=mkosi.build --tool=podman
```

Сборка занимает **10–30 минут**. Результат: `windos-live.iso` (~2.5–3.5 GB).

### Тестирование в QEMU/KVM
```bash
# UEFI (рекомендую)
qemu-system-x86_64 \
  -m 4G -smp 4 -enable-kvm -cpu host \
  -bios /usr/share/edk2/x64/OVMF_CODE.fd \
  -cdrom windos-live.iso \
  -device virtio-gpu-pci \
  -display gtk,gl=on

# Legacy BIOS
qemu-system-x86_64 -m 4G -enable-kvm -cdrom windos-live.iso
```

### Запись на флешку
```bash
# Ventoy (просто скопируйте .iso на флешку с Ventoy) — РЕКОМЕНДУЮ

# Или dd
sudo dd if=windos-live.iso of=/dev/sdX bs=4M status=progress && sync
```

## Структура проекта

```
windos/
├── mkosi.default          # Основной конфиг образа (пакеты, локаль, пользователи, сервисы)
├── mkosi.build            # Пост-установочный скрипт (брендинг, Cinnamon, Calamares, snapper)
├── build.sh               # Удобный скрипт сборки
├── packages/              # PKGBUILD для windos-* пакетов (позже)
│   ├── windos-branding/
│   ├── windos-installer/
│   ├── windos-settings/
│   └── windos-meta/
├── calamares/             # Доп. конфиги инсталлятора
└── overlays/              # Файлы, ложатся в / (etc, usr/share)
    └── etc/
```

## Live-система

При загрузке ISO:
- **Пользователь**: `liveuser` (пароль: `liveuser`)
- **Root**: `windos` (пароль: `windos`)
- **Автовход**: включен
- **DE**: Cinnamon с темой Adwaita-dark + Papirus-Dark
- **Панель**: снизу, меню «Пуск» слева, системный трей справа

## Установка на диск

1. Загрузитесь с ISO
2. На рабочем столе ярлык «Install WindOS» или в меню → System Tools → Install WindOS
3. Calamares проведёт через шаги:
   - Язык / Клавиатура
   - **Разметка диска** (авто: btrfs + subvolumes @, @home, @snapshots; или ручная)
   - Пользователь (добавляется в `wheel` → sudo без пароля)
   - Загрузчик (GRUB, тема WindOS)
   - Итоговая проверка → Установка
4. Перезагрузка → Готово!

## После установки: первое включение

```bash
# Обновление зеркал (автоматически через reflector.timer)
sudo reflector --country Russia,Germany --protocol https --latest 20 --sort rate --save /etc/pacman.d/mirrorlist

# Полное обновление (создаст снапшот через timeshift-autosnap)
sudo pacman -Syu

# AUR helper (yay) — уже в ISO
yay -S <пакет>

# Снапшоты
sudo snapper list                    # список
sudo snapper create -d "manual"      # ручной
sudo grub-mkconfig -o /boot/grub/grub.cfg  # обновить меню GRUB со снапшотами
```

## Свой репозиторий WindOS (планируется)

```bash
# В /etc/pacman.conf добавить:
[windos]
Server = https://repo.windos.example.com/$arch
SigLevel = Required DatabaseOptional
```

Пакеты в репо:
- `windos-branding` — GRUB, Plymouth, SDDM/LightDM, Cinnamon темы
- `windos-installer` — Calamares модули + брендинг
- `windos-settings` — dconf дефолты, polkit, mime, шрифты
- `windos-meta` — мета-пакет, тянет всё выше

## Дорожная карта

### v1.0 (MVP) — сейчас
- [x] Базовый mkosi-конфиг
- [x] Cinnamon + LightDM + тема
- [x] GRUB + Plymouth брендинг
- [x] Calamares с btrfs subvolumes
- [x] Snapper + grub-btrfs + timeshift-autosnap
- [ ] Сборка и тест ISO
- [ ] Исправление багов

### v1.1 — Полировка
- [ ] windos-branding пакет (вынести темы из mkosi.build)
- [ ] windos-installer пакет (Calamares модули)
- [ ] windos-settings пакет (dconf, polkit)
- [ ] windos-meta мета-пакет
- [ ] Свой репозиторий (GitHub Pages / Cloudflare R2)
- [ ] OEM-режим Calamares (для предустановки)
- [ ] Автообновления (systemd timer + pacman hook)

### v1.2 — UX
- [ ] Приложение «WindOS Welcome» (первый запуск: драйверы, кодеки, настройки)
- [ ] Настройка темы: тёмная/светная/авто, акцентный цвет
- [ ] Глобальное меню (AppMenu) как опция
- [ ] Улучшенный системный трей
- [ ] Интеграция Flatpak (Flathub включён из коробки)

### v2.0 — Madia
- [ ] ISO-образы: Minimal (без DE), KDE Plasma, GNOME, Hyprland редакции
- [ ] ARM64 сборки (Raspberry Pi, Pine64)
- [ ] Secure Boot подпись (shim + grub)
- [ ] Netboot / PXE установка

## Участие в разработке

1. Форкните репозиторий
2. Внесите изменения в `mkosi.default`, `mkosi.build` или `packages/`
3. Соберите ISO локально: `./build.sh`
4. Протестируйте в QEMU
5. Создайте Pull Request

## Лицензия

Код конфигурации: **MIT**  
Собранные пакеты: лицензии соответствующих апстримов (GPL, LGPL, MIT и др.)

## Ссылки

- [mkosi документация](https://mkosi.systemservice.org/)
- [Cinnamon Desktop](https://cinnamon-spices.linuxmint.com/)
- [Calamares Installer](https://calamares.io/)
- [snapper](https://github.com/openSUSE/snapper)
- [grub-btrfs](https://github.com/Antynea/grub-btrfs)
- [Arch Linux](https://archlinux.org/)#   w i n d o s  
 