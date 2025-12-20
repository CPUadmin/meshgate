# MESHgate API v0.1

## GET /api/rooms
[{id:1, name:"Кухня", devices:[] }]

## POST /api/rooms
{ name: "Гостиная" } → 201 {id:2, name:"Гостиная"}

## DELETE /api/rooms/1

## GET /api/devices  
[{id:1, name:"Лампа", ip:"192.168.1.100", mac:"AA:BB:CC"}]

## POST /api/devices/discover
Запуск поиска → 202 {taskId:"abc123"}
