import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:jg_chat/models/user_model.dart';
import 'package:jg_chat/theme/app_theme.dart';

class FriendListItem extends StatelessWidget {
  const FriendListItem({
    super.key,
    required this.friend,
    required this.lastSeenText,
    required this.onTap,
    required this.onRemove,
    required this.onBlock,
  });
  final UserModel friend;
  final String lastSeenText;
  final Function() onTap;
  final Function() onRemove;
  final Function() onBlock;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.primaryColor,
                    child:
                        friend.photoURL.isNotEmpty
                            ? ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.network(
                                friend.photoURL,
                                width: 56,
                                height: 56,
                                fit: BoxFit.cover,
                              ),
                            )
                            : _buildDefaultAvator(),
                  ),
                  if (friend.isOnline)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      friend.displayName,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 4),
                    Text(
                      friend.email,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondaryColor,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2),
                    Text(
                      lastSeenText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color:
                            friend.isOnline
                                ? AppTheme.successColor
                                : AppTheme.textSecondaryColor,
                        fontWeight:
                            friend.isOnline
                                ? FontWeight.w600
                                : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton(
                onSelected: (value) {
                  if (value == 'message') {
                    onTap();
                  } else if (value == 'remote') {
                    onRemove();
                  } else if (value == 'block') {
                    onBlock();
                  }
                },
                itemBuilder:
                    (context) => [
                      PopupMenuItem(
                        value: 'message',
                        child: ListTile(
                          leading: Icon(
                            Icons.chat_bubble_outline,
                            color: AppTheme.primaryColor,
                          ),
                          contentPadding: EdgeInsets.zero,
                          title: Text('채팅'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'remove',
                        child: ListTile(
                          leading: Icon(
                            Icons.person_remove_outlined,
                            color: AppTheme.errorColor,
                          ),
                          contentPadding: EdgeInsets.zero,
                          title: Text('친구 삭제'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'block',
                        child: ListTile(
                          leading: Icon(
                            Icons.block,
                            color: AppTheme.errorColor,
                          ),
                          contentPadding: EdgeInsets.zero,
                          title: Text('친구 차단'),
                        ),
                      ),
                    ],
                icon: Icon(Icons.more_vert),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Text _buildDefaultAvator() {
    return Text(
      friend.displayName.isNotEmpty ? friend.displayName[0].toUpperCase() : '?',
      style: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
