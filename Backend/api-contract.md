# MESHgate API v0.1

## Модели

Room {
  id: string
  name: string
  status: "active" | "inactive"
  temporary: boolean
}

Device {
  id: string
  name: string
  ip?: string
  mac?: string
  group: "PC" | "PR" | "Other"
  os: "Windows" | "Linux" | "macOS" | "Unknown"
  status: "online" | "offline" | "warning"
  roomId?: string
}

## Эндпоинты

GET /api/rooms
GET /api/devices

POST /api/rooms
  body: { name: string, temporary?: boolean }

PATCH /api/rooms/{id}
  body: { name?: string, temporary?: boolean }

DELETE /api/rooms/{id}

POST /api/devices
PATCH /api/devices/{id}
DELETE /api/devices/{id}

POST /api/devices/discover
  → 202 { taskId }
GET /api/devices/discover/{taskId}
  → { status, candidates: Device[] }
