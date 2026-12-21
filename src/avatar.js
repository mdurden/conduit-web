// Users without a picture, or whose picture URL no longer loads, get the
// RealWorld default avatar, bundled in public/. The API's old default
// (api.realworld.io/images/smiley-cyrus.jpeg) points at a host that is gone.
export const DEFAULT_AVATAR = `${process.env.PUBLIC_URL}/default-avatar.svg`;

export const avatarSrc = (image) => image || DEFAULT_AVATAR;

// onError handler: swap a broken picture for the default, once.
export const showDefaultAvatar = (event) => {
  const img = event.currentTarget;
  if (!img.src.endsWith('/default-avatar.svg')) {
    img.src = DEFAULT_AVATAR;
  }
};
