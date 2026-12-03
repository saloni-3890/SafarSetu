import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../services/emergency_contact_service.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  final EmergencyContactService service = EmergencyContactService();

  List<dynamic> contacts = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadContacts();
  }

  Future<void> loadContacts() async {
    setState(() {
      loading = true;
    });

    try {
      final data = await service.getContacts();

      if (!mounted) return;

      setState(() {
        contacts = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to load contacts: $e")));
    }
  }

  void showAddContactDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final relationController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Add Emergency Contact"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: "Name",
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: "Phone",
                    prefixIcon: Icon(Icons.phone),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: relationController,
                  decoration: const InputDecoration(
                    labelText: "Relation",
                    prefixIcon: Icon(Icons.people),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text("CANCEL"),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final phone = phoneController.text.trim();
                final relation = relationController.text.trim();

                if (name.isEmpty || phone.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Name and phone are required"),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext);

                final success = await service.addContact(name, phone, relation);

                if (!mounted) return;

                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Emergency contact added successfully"),
                    ),
                  );

                  loadContacts();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Failed to add emergency contact"),
                    ),
                  );
                }
              },
              child: const Text("ADD"),
            ),
          ],
        );
      },
    );
  }

  void showEditContactDialog(dynamic contact) {
    final nameController = TextEditingController(text: contact["name"] ?? "");

    final phoneController = TextEditingController(text: contact["phone"] ?? "");

    final relationController = TextEditingController(
      text: contact["relation"] ?? "",
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Edit Emergency Contact"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: "Name",
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: "Phone",
                    prefixIcon: Icon(Icons.phone),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: relationController,
                  decoration: const InputDecoration(
                    labelText: "Relation",
                    prefixIcon: Icon(Icons.people),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text("CANCEL"),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final phone = phoneController.text.trim();
                final relation = relationController.text.trim();

                if (name.isEmpty || phone.isEmpty) {
                  return;
                }

                Navigator.pop(dialogContext);

                final success = await service.updateContact(
                  contact["id"],
                  name,
                  phone,
                  relation,
                );

                if (!mounted) return;

                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Contact updated successfully"),
                    ),
                  );

                  loadContacts();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Failed to update contact")),
                  );
                }
              },
              child: const Text("UPDATE"),
            ),
          ],
        );
      },
    );
  }

  Future<void> registerTestFcmToken(dynamic contact) async {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();

      if (fcmToken == null) {
        debugPrint("FCM token not available");
        return;
      }

      debugPrint("TEST FCM TOKEN: $fcmToken");

      final success = await service.saveContactFcmToken(
        contact["id"],
        fcmToken,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? "FCM token saved for ${contact["name"]}"
                : "Failed to save FCM token",
          ),
        ),
      );

      if (success) {
        loadContacts();
      }
    } catch (e) {
      debugPrint("FCM token registration error: $e");

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("FCM error: $e")));
    }
  }

  Future<void> linkContactUser(dynamic contact) async {
    final controller = TextEditingController();

    final userId = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Link SheShield User"),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: "User ID",
              hintText: "Example: 2",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text("CANCEL"),
            ),
            ElevatedButton(
              onPressed: () {
                final id = int.tryParse(controller.text.trim());

                if (id != null) {
                  Navigator.pop(dialogContext, id);
                }
              },
              child: const Text("LINK"),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (userId == null) return;

    final success = await service.linkContactUser(contact["id"], userId);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? "Contact linked successfully" : "Failed to link contact",
        ),
      ),
    );

    if (success) {
      loadContacts();
    }
  }

  Future<void> deleteContact(int id) async {
    final success = await service.deleteContact(id);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Contact deleted")));

      loadContacts();
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Failed to delete contact")));
    }
  }

  Future<void> confirmDeleteContact(dynamic contact) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Delete Emergency Contact?"),
          content: Text("Are you sure you want to delete ${contact["name"]}?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text("CANCEL"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text("DELETE"),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    await deleteContact(contact["id"]);
  }

  @override
  @override
  Widget build(BuildContext context) {
    const primaryPurple = Color(0xFF7965C1);
    const lightPurple = Color(0xFFF1EDFC);
    const primaryTeal = Color(0xFF36A99D);
    const darkNavy = Color(0xFF25243A);
    const softBackground = Color(0xFFF9F8FD);

    return Scaffold(
      backgroundColor: softBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: softBackground,
        foregroundColor: darkNavy,
        title: const Text(
          "Trusted Circle",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadContacts,
            tooltip: "Refresh contacts",
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: showAddContactDialog,
        backgroundColor: primaryPurple,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text(
          "Add Contact",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: primaryPurple))
          : RefreshIndicator(
              color: primaryPurple,
              onRefresh: loadContacts,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                children: [
                  // Header card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [primaryPurple, Color(0xFF9B88D9)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: primaryPurple.withValues(alpha: 0.22),
                          blurRadius: 16,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Your Trusted Circle",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "People you trust and can reach during an emergency.",
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 15),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  "${contacts.length} Trusted Contact${contacts.length == 1 ? '' : 's'}",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          height: 72,
                          width: 72,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.shield_rounded,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Emergency Contacts",
                        style: TextStyle(
                          color: darkNavy,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "${contacts.length} added",
                        style: const TextStyle(
                          color: primaryPurple,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  if (contacts.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 35,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: lightPurple, width: 1.5),
                      ),
                      child: Column(
                        children: [
                          Container(
                            height: 85,
                            width: 85,
                            decoration: const BoxDecoration(
                              color: lightPurple,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.people_alt_rounded,
                              color: primaryPurple,
                              size: 42,
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            "No Trusted Contacts Yet",
                            style: TextStyle(
                              color: darkNavy,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Add your family members or friends so they can be your emergency contacts.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton.icon(
                            onPressed: showAddContactDialog,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryPurple,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text("Add First Contact"),
                          ),
                        ],
                      ),
                    )
                  else
                    ...contacts.map((contact) {
                      final name = (contact["name"] ?? "Unknown").toString();
                      final phone = (contact["phone"] ?? "").toString();
                      final relation = (contact["relation"] ?? "").toString();

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: lightPurple, width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: darkNavy.withValues(alpha: 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  height: 54,
                                  width: 54,
                                  decoration: BoxDecoration(
                                    color: lightPurple,
                                    borderRadius: BorderRadius.circular(17),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    name.isNotEmpty
                                        ? name[0].toUpperCase()
                                        : "?",
                                    style: const TextStyle(
                                      color: primaryPurple,
                                      fontSize: 23,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          color: darkNavy,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.phone_rounded,
                                            size: 14,
                                            color: primaryTeal,
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              phone,
                                              style: const TextStyle(
                                                color: Colors.grey,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (relation.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          relation,
                                          style: const TextStyle(
                                            color: primaryPurple,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  tooltip: "More options",
                                  icon: const Icon(
                                    Icons.more_vert_rounded,
                                    color: darkNavy,
                                  ),
                                  onSelected: (value) {
                                    switch (value) {
                                      case "edit":
                                        showEditContactDialog(contact);
                                        break;
                                      case "delete":
                                        confirmDeleteContact(contact);
                                        break;
                                      case "link":
                                        linkContactUser(contact);
                                        break;
                                      case "fcm":
                                        registerTestFcmToken(contact);
                                        break;
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: "edit",
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit_rounded, size: 19),
                                          SizedBox(width: 10),
                                          Text("Edit Contact"),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: "link",
                                      child: Row(
                                        children: [
                                          Icon(Icons.link_rounded, size: 19),
                                          SizedBox(width: 10),
                                          Text("Link SheShield User"),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: "fcm",
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.notifications_active_rounded,
                                            size: 19,
                                          ),
                                          SizedBox(width: 10),
                                          Text("Register FCM Token"),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: "delete",
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.delete_outline_rounded,
                                            color: Colors.red,
                                            size: 19,
                                          ),
                                          SizedBox(width: 10),
                                          Text(
                                            "Delete Contact",
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Container(height: 1, color: lightPurple),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Icon(
                                  Icons.verified_user_rounded,
                                  color: primaryTeal,
                                  size: 16,
                                ),
                                const SizedBox(width: 7),
                                const Expanded(
                                  child: Text(
                                    "Trusted emergency contact",
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    showEditContactDialog(contact);
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: primaryPurple,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                  ),
                                  child: const Text(
                                    "Edit",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}
