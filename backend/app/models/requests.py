from pydantic import BaseModel

class LoginRequest(BaseModel):
    username: str
    password: str

class CheckinRequest(BaseModel):
    checkin_code: str
