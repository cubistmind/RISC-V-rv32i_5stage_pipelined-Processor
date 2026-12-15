#include<stdio.h>
#include<string.h>
#include<windows.h>
int main() {
char message[100];
int sequence=0;
int received_sequence,received_byte;
FILE *file;

SetConsoleOutputCP(CP_UTF8);
SetConsoleCP(CP_UTF8);
printf("------------------\n");
printf("Welcome to the terminal of my very own RISC-V I 32BIT CPU 🥲🥰🥰\n");
printf("ENTER YOUR MESSAGE HERE:  \n");
fgets(message,sizeof(message),stdin);
message[strcspn(message,"\n")]='\0';
printf("\nYOU TYPED : %s\n",message);
printf("SENDING THIS MESSAGE TO TANJIL'S🫡 CPU~~~~~~~~\n");
printf("CONNECTCING YOUR HDL TO THIS\n");

//COMMUNICATION BETWEEN MY CPU AND CPU TERMINAL
//CONEECTING YOUR HDL MODULE TO THIS C PROGRAM

for (int i=0;message[i]!='\0';i++)
{
    sequence++;
    file=fopen("cpu_input.txt","w");
    fprintf(file,"%d %02X\n",sequence,(unsigned char)message[i]);
    fclose(file);
    while(1)
    {file=fopen("cpu_output.txt","r");
        if(file!=NULL)
        {
            if(fscanf(file,"%d %x",&received_sequence,&received_byte))
            {
                fclose(file);
                if(received_sequence==sequence)
                break;
            }
            else
            {
                fclose(file);
            }
        }
    Sleep(1);
    }

    printf("%c",received_byte);
    fflush(stdout);
remove("cpu_input.txt");
remove("cpu_output.txt");
}

printf("\n\nCOMMUNICATION ACCOMPLSIHED🥹🥹🥹🥹🥹🥹🥹");
return 0;
}
