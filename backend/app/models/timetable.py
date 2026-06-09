from pydantic import BaseModel
from typing import List


class Subject(BaseModel):
    code: str
    title: str
    type: str          # L = Lecture, P = Practical, T = Tutorial, S = Seminar
    grouping: int
    venue: str
    lecturer: str
    start_time: str
    end_time: str


class TimetableModel(BaseModel):
    day: str
    date: str
    subjects: List[Subject]