import { session } from "@hotwired/turbo";
import "@hotwired/turbo-rails";
import "@rails/activestorage";
import { registerServiceWorker } from "./pwa/register";

import "./controllers/index";

session.drive = false;

registerServiceWorker();
