import { initializeApp, getApps, getApp } from "firebase/app";
import { getAuth } from "firebase/auth";
import { getFirestore } from "firebase/firestore";
import { getStorage } from "firebase/storage";
import { getFunctions } from "firebase/functions";

const firebaseConfig = {
    apiKey: "AIzaSyAlCLMEbzY45Ff3Lrj22EspoyNO1O3qFfs",
    authDomain: "dengim-kim.firebaseapp.com",
    projectId: "dengim-kim",
    storageBucket: "dengim-kim.firebasestorage.app",
    messagingSenderId: "12239103870",
    appId: "1:12239103870:web:b0dd97ac27cda36a21f52f",
};

// Singleton pattern for Firebase App
const app = !getApps().length ? initializeApp(firebaseConfig) : getApp();

export const auth = getAuth(app);
export const db = getFirestore(app);
export const storage = getStorage(app);
export const functions = getFunctions(app, "europe-west1");

export default app;
