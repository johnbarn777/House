import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/models/house.dart';
import '../../core/widgets/undo_toast.dart';

/// What gets sent when you share an invite. The code comes last so pasting
/// the whole message into Join still finds it.
String inviteMessage(House house) =>
    'Join ${house.houseName} on House. Open the app, choose Join a house '
    'and enter the code ${house.id}.';

/// Opens the share sheet with [inviteMessage]. [origin] anchors the sheet's
/// popover on iPad.
Future<void> shareInvite(BuildContext origin, House house) async {
  final box = origin.findRenderObject() as RenderBox?;
  try {
    await SharePlus.instance.share(
      ShareParams(
        text: inviteMessage(house),
        subject: 'Join ${house.houseName}',
        sharePositionOrigin: box == null || !box.hasSize
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  } catch (e) {
    if (origin.mounted) {
      showUndoToast(origin, "Couldn't open sharing. Copy the code instead.");
    }
  }
}
