param vmName string
param scriptUri string

// Reference existing RHEL VM
resource vm 'Microsoft.Compute/virtualMachines@2024-03-01' existing = {
  name: vmName
}

// Install Apache + Java + Tomcat
resource installWebServer 'Microsoft.Compute/virtualMachines/extensions@2024-03-01' = {
  parent: vm
  name: 'installApacheTomcat'
  location: resourceGroup().location

  properties: {
    publisher: 'Microsoft.Azure.Extensions'
    type: 'CustomScript'
    typeHandlerVersion: '2.1'

    autoUpgradeMinorVersion: true

    settings: {
      fileUris: [
        scriptUri
      ]
    }

    protectedSettings: {
      commandToExecute: 'bash web-install.sh'
    }
  }
}
