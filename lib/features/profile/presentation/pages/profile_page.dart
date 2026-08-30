import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/profile_state.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    super.initState();
    context.read<ProfileCubit>().loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () => context.read<AuthCubit>().logout(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<ProfileCubit>().loadProfile(),
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (state is ProfileLoading || state is ProfileInitial) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is ProfileError) {
              return _ErrorView(
                message: state.failure.message,
                onRetry: () => context.read<ProfileCubit>().loadProfile(),
              );
            }
            if (state is ProfileLoaded) {
              final user = state.user;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  CircleAvatar(
                    radius: 36,
                    child: Text(
                      user.username.isNotEmpty ? user.username[0].toUpperCase() : '?',
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(user.fullName ?? user.username,
                      style: Theme.of(context).textTheme.titleLarge),
                  if (user.email != null) Text(user.email!),
                  const SizedBox(height: 24),
                  Text('Roles', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (user.roles.isEmpty)
                    const Text('No roles returned by the API.')
                  else
                    Wrap(
                      spacing: 8,
                      children:
                          user.roles.map((r) => Chip(label: Text(r))).toList(),
                    ),
                  const SizedBox(height: 24),
                  Text('Scopes', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (user.scopes.isEmpty)
                    const Text('No scopes returned by the API.')
                  else
                    Wrap(
                      spacing: 8,
                      children:
                          user.scopes.map((s) => Chip(label: Text(s))).toList(),
                    ),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
