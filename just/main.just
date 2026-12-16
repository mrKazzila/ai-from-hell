set dotenv-load := true

godot_bin := env('GODOT_BIN', 'godot')

import 'build.just'
import 'run.just'
import 'quality.just'

mod? local 'local.just'
