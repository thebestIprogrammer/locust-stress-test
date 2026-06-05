"""
Locust yuklama testi — namuna ssenariy (production shablon).

Bu fayl shablon: o'z loyihangizga moslab tahrirlang.
  1. Nishonni .env dagi TARGET_HOST orqali belgilang (yoki web UI da kiriting).
  2. @task lar ichidagi endpoint'larni o'z API'ngizga moslang.
  3. Autentifikatsiya kerak bo'lsa — on_start ichida login qiling.

Vazn (@task(N)): N qancha katta bo'lsa, o'sha vazifa shuncha tez-tez chaqiriladi.
Faker — realistik (tasodifiy) test ma'lumotlari uchun; image ichida o'rnatilgan.
"""
from faker import Faker
from locust import HttpUser, between, task

fake = Faker()


class WebsiteUser(HttpUser):
    # Har bir virtual foydalanuvchi so'rovlar orasida 1-3 soniya "o'ylab turadi"
    # (real odam xatti-harakatiga o'xshatish). To'liq yuk uchun: constant(0).
    wait_time = between(1, 3)

    def on_start(self):
        """Har bir foydalanuvchi uchun test boshida bir marta ishlaydi (masalan, login)."""
        # --- Namuna: login (o'z API'ngizga moslang yoki o'chiring) ---
        # Maxfiy ma'lumotni .env dan olish uchun: import os; os.getenv("TEST_USER")
        # resp = self.client.post("/api/auth/login", json={
        #     "username": fake.user_name(),
        #     "password": "demo",
        # })
        # if resp.ok:
        #     token = resp.json().get("token")
        #     self.client.headers.update({"Authorization": f"Bearer {token}"})
        pass

    @task(5)
    def home(self):
        self.client.get("/")

    @task(3)
    def search(self):
        # Har xil qidiruv so'zlari (Faker) — real trafikka o'xshash.
        # name= bilan natijalar bitta qatorda yig'iladi (URL har xil bo'lsa ham).
        self.client.get(f"/api/items?q={fake.word()}", name="/api/items?q=[word]")

    @task(1)
    def item_detail(self):
        # catch_response — javobni o'zimiz tekshiramiz va kerak bo'lsa "fail" deb belgilaymiz
        with self.client.get("/api/items/1", name="/api/items/[id]", catch_response=True) as resp:
            if resp.status_code == 404:
                resp.failure("topilmadi (404)")
