from fastapi import FastAPI

app = FastAPI(title="MESHgate API")

@app.get("/api/rooms")
async def get_rooms():
    return [{"id": 1, "name": "Кухня", "devices": []}]
