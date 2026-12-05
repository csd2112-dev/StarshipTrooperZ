'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"assets/AssetManifest.bin": "33bf1c9fdaa756dd86a16a6a1eeb25e8",
"assets/AssetManifest.bin.json": "dcc37edc0659bd4f236d137146167366",
"assets/AssetManifest.json": "97b945e8fa6f9dbd25063255686e9c5a",
"assets/assets/audio/alert.wav": "28fcc10e2c470cea033e81da92f2daf7",
"assets/assets/audio/ambient_bridge.wav": "61887bec16e8940b8cce651ded512992",
"assets/assets/audio/arrive.wav": "169c8c2ddff4d62766c9fdb3d5d9a189",
"assets/assets/audio/decision.wav": "8776bb2cf3e850859fb20dba8b921de2",
"assets/assets/audio/discovery.wav": "dec085bdc0b013c1a9ca80a7f31cc7a0",
"assets/assets/audio/failure.wav": "e797f57aef4163c83e478102d1c099ee",
"assets/assets/audio/jump.wav": "9578e1e08476b9226b78b8ba6bb69564",
"assets/assets/audio/success.wav": "48602fbd5511e02a6221b7792916e0bc",
"assets/assets/audio/ui_back.wav": "7d3f05f0db687ec1c191e9d362203267",
"assets/assets/audio/ui_confirm.wav": "ec34e1a2be00879274af1cfdcef2b5d2",
"assets/assets/audio/ui_tap.wav": "a2ff5c7b43e0d3510fcc6aabc51f775b",
"assets/assets/audio/upgrade.wav": "487ddbf8adf4c8cb0b2d9ede8f8b4e7a",
"assets/assets/fonts/IBMPlexMono-Medium.ttf": "63c2dc54dd9c1781b0463abe6f862ff2",
"assets/assets/fonts/IBMPlexMono-Regular.ttf": "560033d0c7f211d501610a5edf60ded2",
"assets/assets/fonts/IBMPlexSans-Italic.ttf": "fee71e0c451bd229a7ec5154a0434b12",
"assets/assets/fonts/IBMPlexSans-Medium.ttf": "5e5972477af600437a5e14b70a7ff400",
"assets/assets/fonts/IBMPlexSans-Regular.ttf": "a2478282548b268987c22638650adce7",
"assets/assets/fonts/IBMPlexSans-SemiBold.ttf": "202576784adf9e94f2137b624409f4bc",
"assets/assets/fonts/Rajdhani-Bold.ttf": "e47853a6babeac4f1aefd0d92b396bfd",
"assets/assets/fonts/Rajdhani-Medium.ttf": "c2879e8261436f92a70753cf8784380a",
"assets/assets/fonts/Rajdhani-SemiBold.ttf": "199e3623690bf2235928af1c7cc69514",
"assets/assets/images/ship_hero.png": "9c387145501a1d83467dcef349f5c66e",
"assets/assets/images/ship_side.png": "9878aa48d67cc09ea63a57373c0257fd",
"assets/assets/images/ship_top.png": "477a02283ac453e85e5309bd29024c01",
"assets/FontManifest.json": "af40413651f1b262c930c31fea298909",
"assets/fonts/MaterialIcons-Regular.otf": "35067b9984ddfe5a23a83da79b277174",
"assets/NOTICES": "bd7423bde7924fc7ebefbfc0ba7f79f0",
"assets/packages/cupertino_icons/assets/CupertinoIcons.ttf": "33b7d9392238c04c131b6ce224e13711",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"canvaskit/canvaskit.js": "140ccb7d34d0a55065fbd422b843add6",
"canvaskit/canvaskit.js.symbols": "58832fbed59e00d2190aa295c4d70360",
"canvaskit/canvaskit.wasm": "07b9f5853202304d3b0749d9306573cc",
"canvaskit/chromium/canvaskit.js": "5e27aae346eee469027c80af0751d53d",
"canvaskit/chromium/canvaskit.js.symbols": "193deaca1a1424049326d4a91ad1d88d",
"canvaskit/chromium/canvaskit.wasm": "24c77e750a7fa6d474198905249ff506",
"canvaskit/skwasm.js": "1ef3ea3a0fec4569e5d531da25f34095",
"canvaskit/skwasm.js.symbols": "0088242d10d7e7d6d2649d1fe1bda7c1",
"canvaskit/skwasm.wasm": "264db41426307cfc7fa44b95a7772109",
"canvaskit/skwasm_heavy.js": "413f5b2b2d9345f37de148e2544f584f",
"canvaskit/skwasm_heavy.js.symbols": "3c01ec03b5de6d62c34e17014d1decd3",
"canvaskit/skwasm_heavy.wasm": "8034ad26ba2485dab2fd49bdd786837b",
"favicon.png": "5dcef449791fa27946b3d35ad8803796",
"flutter.js": "888483df48293866f9f41d3d9274a779",
"flutter_bootstrap.js": "9695e8579819ddd9c6378ac59b7f4067",
"icons/Icon-192.png": "ac9a721a12bbc803b44f645561ecb1e1",
"icons/Icon-512.png": "96e752610906ba2a93c65f8abe1645f1",
"icons/Icon-maskable-192.png": "c457ef57daa1d16f64b27b786ec2ea3c",
"icons/Icon-maskable-512.png": "301a7604d45b3e739efc881eb04896ea",
"index.html": "ac108f53358346544912d5912ef27dd8",
"/": "ac108f53358346544912d5912ef27dd8",
"main.dart.js": "ee64e798f24b5a983b70942a5bc89112",
"manifest.json": "e1261e3ffab8c2644d2b7c23152dbfc7",
"version.json": "412c82420e5f242f508a361d679d4d42"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
