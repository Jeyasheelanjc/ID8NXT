import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../cubit/visit_cubit.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/page_frame.dart';
import '../../../../shared/widgets/visit_widgets.dart';

/// Visit capture form that persists locally before sync.
class AddVisitScreen extends StatefulWidget {
  /// Creates the visit form.
  const AddVisitScreen({super.key});
  @override
  State<AddVisitScreen> createState() => _AddVisitScreenState();
}

class _AddVisitScreenState extends State<AddVisitScreen> {
  final form = GlobalKey<FormState>();
  final shop = TextEditingController(), note = TextEditingController();
  String outcome = 'order_placed';
  String? photo;

  /// Picks and copies a shop photo to app documents.
  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final image = await ImagePicker().pickImage(
      source: source,
      imageQuality: 80,
    );
    if (image == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final target = p.join(dir.path, 'photos');
    await Directory(target).create(recursive: true);
    final file = await File(
      image.path,
    ).copy(p.join(target, '${const Uuid().v4()}${p.extension(image.path)}'));
    setState(() => photo = p.basename(file.path));
  }

  /// Validates and saves the visit without waiting for network.
  Future<void> _save() async {
    if (!form.currentState!.validate()) return;
    try {
      await context.read<VisitCubit>().addVisit(
        shop.text,
        outcome,
        note.text,
        photo,
      );
      if (!mounted) return;
      await Fluttertoast.showToast(
        msg: 'Log saved on this phone',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  /// Builds the visit capture fields and save action.
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: PageFrame(
        eyebrow: 'New stop',
        title: 'Log a visit',
        subtitle: 'Saved on your phone first',
        onBack: () => Navigator.of(context).pop(),
        showAppHeader: false,
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Shop name *',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: shop,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Enter the store or outlet name',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter a shop name' : null,
              ),
              const SizedBox(height: 20),
              Text(
                'Visit outcome *',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              OutcomeSelector(
                value: outcome,
                onChanged: (value) => setState(() => outcome = value),
              ),
              const SizedBox(height: 20),
              Text(
                'Note (optional)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: note,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Add details to remember for next time',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Shop photo (optional)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(
                  photo == null ? 'Attach shop photo' : 'Change photo',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  alignment: Alignment.centerLeft,
                  backgroundColor: Colors.white,
                  foregroundColor: headerNavy,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6, left: 2),
                child: Text(
                  'Camera or gallery · Stored on device',
                  style: TextStyle(fontSize: 12, color: Color(0xff434655)),
                ),
              ),
              if (photo != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: PhotoPreview(name: photo!, height: 160),
                ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Save visit'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
