from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Literal, Optional, List
import uuid

app = FastAPI(title="MESHgate API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

RoomStatus = Literal["active", "inactive"]
DeviceGroup = Literal["PC", "PR", "Other"]
DeviceOS = Literal["Windows", "Linux", "macOS", "Unknown"]
DeviceStatus = Literal["online", "offline", "warning"]


class Room(BaseModel):
    id: str
    name: str
    status: RoomStatus = "inactive"
    temporary: bool = False
    memberDeviceIds: List[str] = []


class Device(BaseModel):
    id: str
    name: str
    group: DeviceGroup
    os: DeviceOS = "Unknown"
    status: DeviceStatus = "offline"
    ip: Optional[str] = None
    mac: Optional[str] = None


class CreateRoom(BaseModel):
    name: str


class RenameRoom(BaseModel):
    name: str


class SetRoomTemporary(BaseModel):
    temporary: bool


class UpdateRoomMembers(BaseModel):
    memberDeviceIds: List[str]


class CreateDevice(BaseModel):
    name: str
    group: DeviceGroup
    os: DeviceOS = "Unknown"
    status: DeviceStatus = "offline"
    ip: Optional[str] = None
    mac: Optional[str] = None


class UpdateDevice(BaseModel):
    name: Optional[str] = None
    group: Optional[DeviceGroup] = None
    os: Optional[DeviceOS] = None
    status: Optional[DeviceStatus] = None
    ip: Optional[str] = None
    mac: Optional[str] = None


ROOMS: List[Room] = [
    Room(id="wg-0", name="WG-0", status="active", temporary=False, memberDeviceIds=[]),
    Room(id="wg-1", name="WG-1", status="inactive", temporary=False, memberDeviceIds=[]),
]

DEVICES: List[Device] = []


def get_room(room_id: str) -> Room:
    for r in ROOMS:
        if r.id == room_id:
            return r
    raise HTTPException(status_code=404, detail="Room not found")


def get_device(device_id: str) -> Device:
    for d in DEVICES:
        if d.id == device_id:
            return d
    raise HTTPException(status_code=404, detail="Device not found")


@app.get("/api/rooms", response_model=List[Room])
async def api_get_rooms():
    return ROOMS


@app.post("/api/rooms", response_model=Room)
async def api_create_room(body: CreateRoom):
    r = Room(
        id=f"wg-{uuid.uuid4().hex[:6]}",
        name=body.name,
        status="inactive",
        temporary=False,
        memberDeviceIds=[],
    )
    ROOMS.append(r)
    return r


@app.patch("/api/rooms/{room_id}/rename", response_model=Room)
async def api_rename_room(room_id: str, body: RenameRoom):
    r = get_room(room_id)
    r.name = body.name
    return r


@app.delete("/api/rooms/{room_id}")
async def api_delete_room(room_id: str):
    global ROOMS
    ROOMS = [r for r in ROOMS if r.id != room_id]
    return {"ok": True}


@app.patch("/api/rooms/{room_id}/temporary", response_model=Room)
async def api_set_room_temporary(room_id: str, body: SetRoomTemporary):
    r = get_room(room_id)
    r.temporary = body.temporary
    return r


@app.patch("/api/rooms/{room_id}/members", response_model=Room)
async def api_update_room_members(room_id: str, body: UpdateRoomMembers):
    r = get_room(room_id)
    r.memberDeviceIds = body.memberDeviceIds
    r.status = "active" if len(body.memberDeviceIds) > 0 else "inactive"
    return r


@app.get("/api/devices", response_model=List[Device])
async def api_get_devices():
    return DEVICES


@app.post("/api/devices", response_model=Device)
async def api_create_device(body: CreateDevice):
    d = Device(id=f"dev-{uuid.uuid4().hex[:6]}", **body.model_dump())
    DEVICES.append(d)
    return d


@app.patch("/api/devices/{device_id}", response_model=Device)
async def api_update_device(device_id: str, body: UpdateDevice):
    d = get_device(device_id)
    patch = body.model_dump(exclude_unset=True)
    for k, v in patch.items():
        setattr(d, k, v)
    return d


@app.delete("/api/devices/{device_id}")
async def api_delete_device(device_id: str):
    global DEVICES
    DEVICES = [d for d in DEVICES if d.id != device_id]
    return {"ok": True}
