export const presentMember = ({ member, user }) => ({
  userId: member.userId.toString(),
  name: user.name,
  role: member.role,
  status: member.status,
  joinedAt: member.joinedAt.toISOString(),
});
