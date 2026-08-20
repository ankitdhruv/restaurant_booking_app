import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import '../auth/login_screen.dart';


class CustomerProfileScreen extends StatefulWidget {

  const CustomerProfileScreen({super.key});


  @override
  State<CustomerProfileScreen> createState()
  => _CustomerProfileScreenState();

}



class _CustomerProfileScreenState
    extends State<CustomerProfileScreen>{


  @override
  Widget build(BuildContext context){


    final user=context.watch<AuthProvider>().user;


    return Scaffold(

      backgroundColor:AppTheme.background,


      appBar:AppBar(

        title:const Text("Profile"),

        automaticallyImplyLeading:false,


        actions:[

          IconButton(

            icon:const Icon(Icons.edit),

            onPressed:(){

              _editProfile(context);

            },

          )

        ],

      ),



      body:ListView(

        padding:const EdgeInsets.all(20),


        children:[



          Center(

            child:Column(

              children:[


                Container(

                  width:80,
                  height:80,


                  decoration:BoxDecoration(

                    color:AppTheme.primary,

                    shape:BoxShape.circle,

                  ),



                  child:Center(

                    child:Text(

                      user?.name.isNotEmpty==true
                          ? user!.name[0].toUpperCase()
                          :"U",


                      style:GoogleFonts.dmSans(

                          color:Colors.white,

                          fontSize:32,

                          fontWeight:FontWeight.bold

                      ),

                    ),

                  ),

                ),



                const SizedBox(height:16),



                Text(

                  user?.name ?? "",


                  style:GoogleFonts.dmSans(

                      color:Colors.white,

                      fontSize:22,

                      fontWeight:FontWeight.bold

                  ),

                ),



                const SizedBox(height:5),



                Text(

                  user?.email ?? "",


                  style:GoogleFonts.dmSans(

                    color:AppTheme.textMuted,

                  ),

                ),



                const SizedBox(height:10),



                Container(

                  padding:const EdgeInsets.symmetric(
                      horizontal:12,
                      vertical:5
                  ),


                  decoration:BoxDecoration(

                    color:AppTheme.primary.withValues(alpha:0.1),

                    borderRadius:BorderRadius.circular(20),

                  ),



                  child:Text(

                    "Customer",

                    style:GoogleFonts.dmSans(

                      color:AppTheme.primary,

                    ),

                  ),

                ),



              ],

            ),

          ),





          const SizedBox(height:30),




          _section("Account"),



          _tile(
              Icons.person_outline,
              "Full Name",
              user?.name ?? ""
          ),



          _tile(
              Icons.email_outlined,
              "Email",
              user?.email ?? ""
          ),




          _tile(
              Icons.phone_outlined,
              "Phone",
              user?.phone ?? ""
          ),



          _tile(
              Icons.location_on_outlined,
              "City",
              "Rajkot, Gujarat"
          ),





          const SizedBox(height:25),



          _section("App"),





          _actionTile(

              Icons.info_outline,

              "About TableBook",

                  (){


                showAboutDialog(

                    context:context,

                    applicationName:"TableBook",

                    applicationVersion:"1.0.0",

                    children:const[

                      Text(
                          "TableBook is a restaurant table reservation application."
                      )

                    ]

                );


              }

          ),





          _actionTile(

              Icons.privacy_tip_outlined,

              "Privacy Policy",

                  (){


                Navigator.push(

                    context,

                    MaterialPageRoute(

                        builder:(_)=>const PrivacyPolicyScreen()

                    )

                );


              }

          ),





          const SizedBox(height:25),




          OutlinedButton.icon(

            onPressed:(){

              _signOut(context);

            },


            icon:const Icon(
                Icons.logout,
                color:AppTheme.error
            ),


            label:Text(

              "Sign Out",

              style:GoogleFonts.dmSans(

                  color:AppTheme.error

              ),

            ),

          )



        ],


      ),


    );


  }







// EDIT PROFILE


  void _editProfile(BuildContext context){


    final user=context.read<AuthProvider>().user;



    final nameController=
    TextEditingController(
        text:user?.name
    );



    final phoneController=
    TextEditingController(
        text:user?.phone
    );





    showDialog(

        context:context,


        builder:(ctx){


          return AlertDialog(

            backgroundColor:AppTheme.surface,


            title:Text(

              "Edit Profile",

              style:GoogleFonts.dmSans(
                  color:Colors.white
              ),

            ),



            content:Column(

              mainAxisSize:MainAxisSize.min,


              children:[


                TextField(

                  controller:nameController,

                  style:const TextStyle(
                      color:Colors.white
                  ),

                  decoration:const InputDecoration(

                      labelText:"Name"

                  ),

                ),




                TextField(

                  controller:phoneController,

                  keyboardType:TextInputType.phone,

                  style:const TextStyle(
                      color:Colors.white
                  ),

                  decoration:const InputDecoration(

                      labelText:"Phone"

                  ),

                ),


              ],

            ),






            actions:[


              TextButton(

                onPressed:()async{


                  await FirebaseFirestore.instance
                      .collection("users")
                      .doc(user!.uid)
                      .update({

                    "name": nameController.text.trim(),

                    "phone": phoneController.text.trim(),

                  });


// update provider instantly

                  context.read<AuthProvider>().updateProfile(

                    name: nameController.text.trim(),

                    phone: phoneController.text.trim(),

                  );



                  if(!mounted)return;


                  Navigator.pop(context);



                  ScaffoldMessenger.of(context)
                      .showSnackBar(

                      const SnackBar(

                          content:Text(
                              "Profile Updated Successfully"
                          )

                      )

                  );


                },



                child:const Text("UPDATE"),


              )


            ],



          );


        }


    );


  }








  Widget _section(String title){

    return Padding(

      padding:const EdgeInsets.only(bottom:8),

      child:Text(

        title,

        style:GoogleFonts.dmSans(

          color:AppTheme.textMuted,

          fontWeight:FontWeight.bold,

        ),

      ),

    );

  }








  Widget _tile(

      IconData icon,

      String label,

      String value

      ){


    return Container(

      margin:const EdgeInsets.only(bottom:10),

      padding:const EdgeInsets.all(14),



      decoration:BoxDecoration(

        color:AppTheme.surface,

        borderRadius:BorderRadius.circular(12),

        border:Border.all(

            color:AppTheme.cardBorder

        ),

      ),



      child:Row(

        children:[


          Icon(icon,color:AppTheme.textMuted),


          const SizedBox(width:12),



          Expanded(

            child:Column(

              crossAxisAlignment:CrossAxisAlignment.start,


              children:[


                Text(

                  label,

                  style:GoogleFonts.dmSans(

                      color:AppTheme.textMuted,

                      fontSize:12

                  ),

                ),



                Text(

                  value,

                  style:GoogleFonts.dmSans(

                      color:Colors.white,

                      fontSize:14

                  ),

                ),



              ],

            ),

          )



        ],

      ),

    );

  }







  Widget _actionTile(

      IconData icon,

      String label,

      VoidCallback tap

      ){


    return ListTile(

      onTap:tap,


      leading:Icon(

          icon,

          color:AppTheme.textMuted

      ),


      title:Text(

        label,

        style:GoogleFonts.dmSans(

            color:Colors.white

        ),

      ),


      trailing:const Icon(

        Icons.chevron_right,

        color:AppTheme.textMuted,

      ),


    );


  }







  void _signOut(BuildContext context)async{


    await context
        .read<AuthProvider>()
        .signOut();



    if(context.mounted){


      Navigator.pushAndRemoveUntil(

          context,

          MaterialPageRoute(

              builder:(_)=>const LoginScreen()

          ),

              (route)=>false

      );


    }


  }


}









class PrivacyPolicyScreen extends StatelessWidget{


  const PrivacyPolicyScreen({super.key});



  @override

  Widget build(BuildContext context){



    return Scaffold(

      backgroundColor:AppTheme.background,


      appBar:AppBar(

        title:const Text(
            "Privacy Policy"
        ),

      ),



      body:Padding(

        padding:const EdgeInsets.all(20),


        child:Text(

          """
TableBook Privacy Policy

We collect only required information:

• Customer Name
• Email Address
• Phone Number
• Booking Details


Your information is used for:

• Restaurant table booking
• Reservation management
• Better user experience


We do not sell or share your personal data.

Thank you for trusting TableBook.
""",



          style:GoogleFonts.dmSans(

              color:Colors.white,

              fontSize:15,

              height:1.5

          ),

        ),

      ),

    );


  }


}