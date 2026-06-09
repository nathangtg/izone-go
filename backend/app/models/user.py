from pydantic import BaseModel

class UserInformation(BaseModel):
    student_id: str
    name: str
    programme: str
    intake: str
    study_mode: str
    semester: str
    current_semester_period: str

class UserLogin(BaseModel):
    student_id: str
    password: str