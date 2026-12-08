# PowerPASS by PRESIONLAB · instalador

Control de gimnasios: miembros, cobros, acceso y nómina. Se instala en **una** computadora y recepción entra desde el
navegador.

Necesitas el **código de acceso** que te entrega PRESIONLAB. El asistente lo pide, lo comprueba e instala PowerPASS.
Si ya está instalado, te ofrece actualizarlo, repararlo o desinstalarlo.

## Antes de empezar

- Internet durante la instalación. Después se puede cobrar y dejar entrar sin internet.
- Escoge la computadora que va a estar siempre encendida. Las demás se conectan a ella por la red del gimnasio.

## Windows 10 y 11

Abre **PowerShell como administrador** (clic derecho en el botón Inicio → *Terminal (Administrador)*) y pega:

```powershell
irm https://raw.githubusercontent.com/indigo2121/powerpass-instalar/main/windows.ps1 | iex
```

Arranca al encender la PC, aunque nadie inicie sesión.

## Debian, Ubuntu o Arch

En una terminal pega:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/indigo2121/powerpass-instalar/main/linux.sh)"
```

Se instala en esa misma computadora (sirve igual en una PC de uso diario o en un servidor) y arranca sola al encenderla.

## Proxmox VE

En Proxmox, **Datacenter → tu nodo → Shell**, pega:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/indigo2121/powerpass-instalar/main/proxmox.sh)"
```

Crea un contenedor nuevo con PowerPASS, sin tocar tus otros contenedores ni máquinas.

## Primer arranque

1. Al terminar, el instalador muestra la dirección (`http://IP:8080`) y un **código de instalación**.
2. Abre esa dirección en el navegador y escribe el código.
3. Pon los datos del gimnasio y crea el usuario del dueño.

## Son dos códigos distintos

| Código | Quién lo da | Para qué |
|---|---|---|
| **De acceso** | PRESIONLAB | Bajar e instalar PowerPASS y sus actualizaciones |
| **De instalación** | El instalador, al terminar | Crear el usuario del dueño, una sola vez |

---

Para actualizar, entra a PowerPASS → **Configuración → Actualizaciones**, o pega la misma línea otra vez.
Al actualizar, reparar o desinstalar, tus datos se quedan en la computadora.

Uso solo con autorización de PRESIONLAB. © 2026 PRESIONLAB. Todos los derechos reservados.
