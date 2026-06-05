"""
Bosqichma-bosqich (step) yuklama — loyihaning sig'imini (capacity) aniqlash uchun.

Foydalanuvchilar sonini bosqichlab oshiradi va har bosqichda bir muddat ushlab turadi.
Qaysi bosqichda javob vaqti (p95) keskin oshsa yoki xatolar (failures) paydo bo'lsa —
loyihaning "shifti" (maksimal sig'imi) taxminan o'sha yerda.

Ishga tushirish:
  # .env da:  LOCUST_FILE=step_load.py
  docker compose up -d           # web UI da yuk avtomatik bosqichlab o'sadi

Eslatma: bu fayl ishlaganda foydalanuvchilar sonini quyidagi jadval boshqaradi,
shuning uchun web UI / komandadagi --users e'tiborga olinmaydi.
"""
from locust import LoadTestShape

from locustfile import WebsiteUser  # noqa: F401 — foydalanuvchi xatti-harakati shu yerdan olinadi


class StepLoadShape(LoadTestShape):
    """Har bosqich: end = bosqich tugaydigan vaqt (sekund, boshlanishdan)."""

    stages = [
        {"end": 60,  "users": 50,  "spawn_rate": 10},
        {"end": 180, "users": 100, "spawn_rate": 10},
        {"end": 300, "users": 200, "spawn_rate": 20},
        {"end": 420, "users": 400, "spawn_rate": 40},
        {"end": 540, "users": 800, "spawn_rate": 80},
    ]

    def tick(self):
        run_time = self.get_run_time()
        for stage in self.stages:
            if run_time < stage["end"]:
                return (stage["users"], stage["spawn_rate"])
        return None  # bosqichlar tugadi — test avtomatik to'xtaydi
