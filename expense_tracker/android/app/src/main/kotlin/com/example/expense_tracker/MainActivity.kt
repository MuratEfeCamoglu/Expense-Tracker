package com.example.expense_tracker

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// local_auth (app lock) needs a FragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "expense_tracker/month_widget")
            .setMethodCallHandler { call, result ->
                if (call.method == "update") {
                    MonthWidgetProvider.save(
                        this,
                        call.argument<String>("title") ?: "",
                        call.argument<String>("spent") ?: "",
                        call.argument<String>("budget"),
                        call.argument<Boolean>("over") ?: false,
                    )
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
