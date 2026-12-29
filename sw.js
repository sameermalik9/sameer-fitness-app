const CACHE = "sameer-fitness-v32";
const FILES = ["./", "./index.html", "./manifest.webmanifest", "./icon.svg", "./guides.js", "./guides-extra.js", "./privacy.html", "./support.html", "./disclaimer.html"];

self.addEventListener("install", (event) => {
  event.waitUntil(
    caches.open(CACHE)
      .then((cache) => cache.addAll(FILES))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("message", (event) => {
  if (event.data === "skipWaiting") self.skipWaiting();
});

/* Network first so updates show right away; full app shell cached for offline use.
   Navigations fall back to the cached index.html even with ?v= query strings. */
self.addEventListener("fetch", (event) => {
  if (event.request.method !== "GET") return;
  const url = new URL(event.request.url);
  if (url.origin !== self.location.origin) return;
  event.respondWith(
    fetch(event.request)
      .then((response) => {
        if (response && response.ok) {
          const copy = response.clone();
          caches.open(CACHE).then((cache) => cache.put(event.request, copy));
        }
        return response;
      })
      .catch(async () => {
        const cached = await caches.match(event.request, { ignoreSearch: true });
        if (cached) return cached;
        if (event.request.mode === "navigate") {
          const shell = await caches.match("./index.html", { ignoreSearch: true });
          if (shell) return shell;
        }
        return new Response("Offline. Open the installed Fitness app once while online so it can save itself on your phone.", {
          status: 503,
          headers: { "Content-Type": "text/plain; charset=utf-8" }
        });
      })
  );
});

/* Rest-timer / future push notifications: tap opens the app. */
self.addEventListener("notificationclick", (event) => {
  event.notification.close();
  event.waitUntil(clients.matchAll({type:"window",includeUncontrolled:true}).then(list=>{
    for(const c of list){ if("focus" in c) return c.focus(); }
    return clients.openWindow("./index.html");
  }));
});
self.addEventListener("push", (event) => {
  let data={title:"Sameer Fitness",body:"Rest done. Next set"};
  try{ if(event.data) data={...data,...event.data.json()}; }catch{}
  event.waitUntil(self.registration.showNotification(data.title,{body:data.body,tag:"rest-timer",icon:"./icon.svg",badge:"./icon.svg"}));
});
