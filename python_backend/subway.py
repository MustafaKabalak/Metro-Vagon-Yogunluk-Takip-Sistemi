import cv2
from ultralytics import YOLO
import firebase_admin
from firebase_admin import credentials, db
import time

MAX_KAPASITE = 22
FIREBASE_URL = 'https://metrotakip-1687c-default-rtdb.europe-west1.firebasedatabase.app/'

IZLEME_SURESI = 15

KAYNAKLAR = [
    "video1.mp4",
    "video2.mp4",
    "video3.mp4",
    "video4.mp4"
]

#FIREBASE BAĞLANTISI
if not firebase_admin._apps:
    cred = credentials.Certificate("serviceAccountKey.json")
    firebase_admin.initialize_app(cred, {'databaseURL': FIREBASE_URL})

model = YOLO("best.pt")

#VAGON İŞLEME FONKSİYONU
def vagonu_izle(vagon_id, video_yolu, sure_limiti):
    pencere_adi = f"CANLI IZLEME: Vagon {vagon_id}"
    cap = cv2.VideoCapture(video_yolu)

    baslangic_zamani = time.time()
    frame_sayaci = 0

    print(f"\n▶VAGON {vagon_id} İZLENİYOR ({sure_limiti} Saniye)")

    while True:

        gecen_sure = time.time() - baslangic_zamani
        kalan_sure = int(sure_limiti - gecen_sure)

        if gecen_sure > sure_limiti:
            print(f"Vagon {vagon_id} süresi doldu. Diğerine geçiliyor...")
            break

        ret, frame = cap.read() #kare al

        # Video bittiyse başa sar
        if not ret:
            cap.set(cv2.CAP_PROP_POS_FRAMES, 0)
            continue

        frame = cv2.resize(frame, (640, 360))

        results = model.predict(frame, verbose=False, classes=[1], conf=0.25)
        kisi_sayisi = len(results[0].boxes)

        #Yoğunluk Hesabı
        yogunluk = int((kisi_sayisi / MAX_KAPASITE) * 100)
        if yogunluk > 100: yogunluk = 10
        #Firebase Güncelleme
        frame_sayaci += 1
        if frame_sayaci % 15 == 0:
            try:
                ref = db.reference(f'stations/station_{vagon_id}')
                ref.update({
                    'density': yogunluk,
                    'kisi_sayisi': kisi_sayisi,
                    'son_guncelleme': int(time.time())
                })
                print(f" Vagon {vagon_id} -> Firebase: %{yogunluk}")
            except:
                pass

        #Ekrana Çiz
        annotated_frame = results[0].plot()

        cv2.putText(annotated_frame, f"IZLENEN: VAGON {vagon_id}", (20, 40),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
        cv2.putText(annotated_frame, f"Kisi: {kisi_sayisi} | Yogunluk: %{yogunluk}", (20, 80),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 2)

        cv2.imshow(pencere_adi, annotated_frame)

        if cv2.waitKey(1) & 0xFF == ord('q'):
            cap.release()
            cv2.destroyAllWindows()
            return False


    cap.release()
    cv2.destroyWindow(pencere_adi)
    return True


#ANA DÖNGÜ
print("SIRALI VAGON TAKİP SİSTEMİ BAŞLATILIYOR")
print(f"Her vagon {IZLEME_SURESI} saniye izlenecek.")

try:
    for i in range(len(KAYNAKLAR)):
        vagon_no = i + 1
        dosya = KAYNAKLAR[i]

        # Fonksiyonu çağır
        devam_etsin_mi = vagonu_izle(vagon_no, dosya, IZLEME_SURESI)

        if not devam_etsin_mi:
            print("Program kullanıcı tarafından sonlandırıldı.")
            break

    print("\nTüm vagonların video işlemleri tamamlandı. Program kapatılıyor.")

except KeyboardInterrupt:
    print("\nDurduruluyor...")
finally:
    cv2.destroyAllWindows()