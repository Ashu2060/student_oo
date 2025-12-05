# 📚 student_oo – Student Verification & Attendance System  
### *(Flutter · Admin Panel · Geofencing · Attendance Tracking)*

---

## 🚀 Overview  
**student_oo** ek modern Flutter-based **student verification, location tracking, and attendance management system** hai.  
Isme Student, Admin, aur Super Admin ke alag dashboards aur functionalities di gayi hain.

---

## ✨ Features

### 👨‍🎓 Student Features
- Student Login (ID + Roll Number)
- Profile Verification + Editing
- Profile Photo Upload
- Live Selfie Capture
- Mock GPS Location Send
- Attendance visible to admin
- Last Sent Location Display

---

### 🛡️ Admin Features
- Create Student Record
- Mark Attendance
- View All Students
- Verify Student Information
- See Student’s Last Location
- Smooth Glassmorphism Dashboard

---

### 👑 Super Admin Features
- Create Admin & Super Admin accounts
- Set Geofence radius + coordinates
- Manage all students & admins
- View attendance + location summary

---

## 🔐 Login Credentials (Mock Testing)

### 🧑‍🎓 Student  
Password: password

shell
Copy code

### 🛡️ Admin  
ID: ad201
Password: adminpass

shell
Copy code

### 👑 Super Admin  
ID: sa101
Password: adminpass

yaml
Copy code

---

## 🎨 UI Highlights
- Beautiful Glassmorphism UI  
- Material 3 design  
- Smooth animations  
- Clean gradients  
- Modern fonts  

---

## 🏗 Project Structure
lib/
├── models/
├── screens/
├── components/
├── data/
└── main.dart

yaml
Copy code

---

## 📡 GPS & Geofencing System

Super Admin set karta hai:

- Latitude  
- Longitude  
- Radius (meters)

System automatically:
- Mock GPS generate karta hai  
- Student ka last location store karta hai  
- Admin dashboard par show karta hai  

---

## 📊 Attendance System

Admin:
- Student ID search karta hai  
- Attendance mark karta hai  
- Duplicate attendance allowed nahi  
- Student list me attendance count visible  

---

## 🧪 Tech Stack

| Feature | Technology |
|--------|------------|
| UI | Flutter Material 3 |
| Fonts | Google Fonts |
| Storage | In-Memory Mock DB |
| State Mgmt | ValueNotifier |
| Images | Image Picker |
| Location | Mock Generator |

---

## ▶️ Run This Project

### 1️⃣ Clone Repository
```bash
git clone https://github.com/Ashu2060/student_oo.git
cd student_oo
2️⃣ Install Packages
bash
Copy code
flutter pub get
3️⃣ Run App
bash
Copy code
flutter run
