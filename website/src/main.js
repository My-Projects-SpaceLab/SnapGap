import "./style.css";
import { startGalaxy } from "./galaxy.js";
const c = document.getElementById("galaxy");
try { if (c) startGalaxy(c); } catch (e) { c && (c.style.background = "radial-gradient(circle at 60% 40%, #2b1a6e, #07051a 70%)"); }
// sections fade in when they come into view
const io = new IntersectionObserver((es) => es.forEach((e) => e.isIntersecting && e.target.classList.add("in")), { threshold: 0.15 });
document.querySelectorAll(".reveal").forEach((el) => io.observe(el));
// "coming soon" buttons don't navigate
document.querySelectorAll("a.btn[href='']").forEach((a) => { a.classList.add("soon"); a.removeAttribute("href"); a.title = "Coming soon"; });
