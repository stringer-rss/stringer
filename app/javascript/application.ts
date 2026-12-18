import { session } from "@hotwired/turbo";
import "@hotwired/turbo-rails";
import "@rails/activestorage";
import { registerServiceWorker } from "./pwa/register";
import { syncPushSubscription } from "./pwa/push_sync";

import "./controllers/index";

session.drive = false;

registerServiceWorker();
void syncPushSubscription();
