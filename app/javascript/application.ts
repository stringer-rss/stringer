import { session } from "@hotwired/turbo";
import "@hotwired/turbo-rails";
import "@rails/activestorage";

import "./controllers/index";

session.drive = false;
