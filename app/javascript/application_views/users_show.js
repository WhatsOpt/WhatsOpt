import { patchJson } from '../utils/dom';

class UserShow {
  constructor(relRoot, userId) {
    this.relRoot = relRoot;
    this.userId = userId;
  }

  start() {
    const { relRoot, userId } = this;
    document.getElementById('reset-api-key').addEventListener('click', async () => {
      try {
        // only the key digest is stored: the new key is returned once
        const response = await patchJson(`${relRoot}/api/v1/users/${userId}/api_key`, {});
        const { api_key: apiKey } = await response.json();
        document.getElementById('user-api-key').textContent = apiKey;
        document.getElementById('user-api-key-hidden').hidden = true;
        document.getElementById('user-api-key-new').hidden = false;
      } catch (error) {
        console.error(error);
      }
    });
  }
}

export default UserShow;
